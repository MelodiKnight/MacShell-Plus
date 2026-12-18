// MacTether — iPhone & AirPods in MacShell, through Tether (github.com/zackb/tether).
//
// Tether's daemon links the iPhone and the AirPods to Linux; this file only listens to what it publishes, through
// ~/.local/bin/macshell-tether (tools/macshell-tether). Everything that shows it reads from here (hub.tether):
//   the menu bar icon + popover and the Control Center tile + page (MacBar.qml), the "iPhone & AirPods" desktop widget
//   (DevicesWidget.qml) and the Settings pane (MacDock.qml).
//
// Off until Settings › iPhone & AirPods turns it on (bar.tetherOn): then nothing runs at all.
//
//   qs -c MacShell ipc call tether status
//   qs -c MacShell ipc call tether check | setup
//   qs -c MacShell ipc call tether mode off|anc|transparency|adaptive
//   qs -c MacShell ipc call tether audio here|phone|auto
import QtQuick
import Quickshell
import Quickshell.Io
import "I18n.js" as I18n

Scope {
    id: root

    property var hub: null
    property var bar: null

    readonly property bool enabled: bar ? bar.tetherOn : false
    readonly property string tool: (Quickshell.env("HOME") || "") + "/.local/bin/macshell-tether"

    // ── live state (one JSON line from `macshell-tether watch` each time something changes) ──
    property var st: ({})
    readonly property bool installed: st.installed === true
    readonly property bool daemon: st.daemon === true
    readonly property var phone: st.phone || ({})
    readonly property var pods: st.airpods || ({})
    readonly property var audio: st.audio || ({})

    readonly property bool phonePaired: daemon && phone.paired === true
    readonly property bool phoneConnected: phonePaired && phone.connected === true
    readonly property int phoneBattery: phoneConnected && phone.battery >= 0 ? phone.battery : -1
    readonly property string phoneName: phone.name || "iPhone"

    readonly property bool podsEnabled: daemon && pods.enabled === true
    readonly property bool podsPaired: daemon && pods.paired === true
    readonly property bool podsConnected: daemon && pods.connected === true
    readonly property string podsName: pods.name || "AirPods"
    readonly property int podsLeft: podsConnected && pods.left >= 0 ? pods.left : -1
    readonly property int podsRight: podsConnected && pods.right >= 0 ? pods.right : -1
    readonly property int podsCase: podsConnected && pods.case >= 0 ? pods.case : -1
    // the lower bud is what matters (macOS shows that one in the menu bar too)
    readonly property int podsLow: podsLeft >= 0 && podsRight >= 0 ? Math.min(podsLeft, podsRight) : Math.max(podsLeft, podsRight)
    readonly property bool podsHasBattery: podsLeft >= 0 || podsRight >= 0 || podsCase >= 0
    readonly property string podsMode: podsConnected ? (pods.anc || "") : ""
    readonly property string audioSetting: audio.setting || "auto"
    readonly property string audioRoute: audio.route || "unavailable"

    // something worth showing (the bar icon hides when neither device is around)
    readonly property bool anyConnected: phoneConnected || podsConnected

    function modeLabel(m) {
        return ({ off: I18n.tr("Off"), anc: I18n.tr("Noise Cancellation"), transparency: I18n.tr("Transparency"), adaptive: I18n.tr("Adaptive") })[m] || "";
    }
    function pctText(v) { return v >= 0 ? v + "%" : "–"; }

    Process {
        id: watchProc
        running: root.enabled
        command: ["python3", root.tool, "watch"]
        stdout: SplitParser {
            onRead: d => {
                var line = String(d).trim();
                if (line === "") return;
                try { root.st = JSON.parse(line); } catch (e) { }
            }
        }
        // the helper is missing (MacShell installed without it) or crashed: try again a bit later
        onExited: (code, status) => { if (root.enabled) retryT.restart(); }
    }
    Timer { id: retryT; interval: 10000; onTriggered: if (root.enabled && !watchProc.running) watchProc.running = true }
    onEnabledChanged: { if (!enabled) st = ({}); else runCheck(); }

    // ── setup check (Settings button) ──
    property var check: null              // last `macshell-tether check` result
    readonly property bool checking: checkProc.running
    readonly property bool toolMissing: check !== null && check.toolMissing === true
    function runCheck() { if (!checkProc.running) checkProc.running = true; }
    Process {
        id: checkProc
        command: ["sh", "-c", "[ -x \"$1\" ] || { echo '{\"toolMissing\":true}'; exit 0; }; python3 \"$1\" check", "sh", root.tool]
        stdout: StdioCollector {
            onStreamFinished: { try { root.check = JSON.parse(text); } catch (e) { root.check = { error: text.trim() }; } }
        }
    }

    // ── interactive setup: the Settings "Set Up…" button opens it in the terminal (Settings › Apps › Terminal) ──
    readonly property bool settingUp: setupProc.running
    function runSetup() {
        if (setupProc.running) return;
        setupProc.command = [(bar && bar.terminal) || "kitty", "-e", "python3", root.tool, "setup"];
        setupProc.running = true;
    }
    Process {
        id: setupProc
        onExited: (code, status) => { root.runCheck(); if (root.enabled && !watchProc.running) watchProc.running = true; }
    }

    // ── actions ──
    function send(args) { Quickshell.execDetached(["python3", root.tool].concat(args)); }
    function setMode(m) { if (["off", "anc", "transparency", "adaptive"].indexOf(m) >= 0) send(["mode", m]); }
    function setAudio(r) { if (["here", "phone", "auto"].indexOf(r) >= 0) send(["audio", r]); }
    function enableAirpods(on) { send(["airpods", on ? "on" : "off"]); checkSoon.restart(); }
    function connectAirpods() { send(["connect-airpods"]); }
    // the Tether app when it is installed, else its website
    readonly property string tetherUrl: "https://github.com/zackb/tether"
    function openTether(installedNow) {
        if (installedNow) Quickshell.execDetached(["sh", "-c", "command -v tether-gtk >/dev/null && exec tether-gtk || exec xdg-open \"$1\"", "sh", root.tetherUrl]);
        else Quickshell.execDetached(["xdg-open", root.tetherUrl]);
    }
    Timer { id: checkSoon; interval: 1200; onTriggered: root.runCheck() }

    IpcHandler {
        target: "tether"
        function status(): string {
            return JSON.stringify({ enabled: root.enabled, state: root.st });
        }
        function check(): void { root.runCheck(); }
        function setup(): void { root.runSetup(); }
        function mode(m: string): void { root.setMode(m); }
        function audio(r: string): void { root.setAudio(r); }
        function enable(on: bool): void { if (root.bar) root.bar.setTetherOn(on); }
    }
}
