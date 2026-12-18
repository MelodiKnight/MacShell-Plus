// MacBananaDrop — BananaDrop: AirDrop-style file sharing, compatible with the free LocalSend app (iPhone, Android, Mac,
// Windows, Linux). The work is done by ~/.local/bin/macshell-bananadrop (tools/macshell-bananadrop); this file runs it,
// keeps its state (hub.bananadrop) and sends it commands. Shown by the menu bar icon + popover (MacBar.qml) and the
// Settings pane (MacDock.qml).
//
// Off until Settings › BananaDrop turns it on (bar.bdOn): then nothing runs at all.
//
//   qs -c MacShell ipc call bananadrop status
//   qs -c MacShell ipc call bananadrop scan
//   qs -c MacShell ipc call bananadrop mode off|contacts|everyone
//   qs -c MacShell ipc call bananadrop send <device name or fingerprint> <path>
import QtQuick
import Quickshell
import Quickshell.Io
import "I18n.js" as I18n

Scope {
    id: root

    property var hub: null
    property var bar: null

    readonly property bool enabled: bar ? bar.bdOn : false
    readonly property string tool: (Quickshell.env("HOME") || "") + "/.local/bin/macshell-bananadrop"
    readonly property string home: Quickshell.env("HOME") || ""
    readonly property string mode: bar ? bar.bdMode : "everyone"
    readonly property string deviceName: bar && bar.bdName !== "" ? bar.bdName : defaultName
    property string defaultName: "Linux PC"
    readonly property string folder: bar && bar.bdDir !== "" ? bar.bdDir : home + "/Downloads"

    // ── live state (one JSON line from the helper each time something changes) ──
    property var st: ({})
    readonly property bool running: daemonProc.running
    readonly property bool ok: st.ok === true
    readonly property string error: st.error || ""
    readonly property var devices: st.devices || []
    readonly property var request: st.request || null
    readonly property var transfers: st.transfers || []
    readonly property bool scanning: st.scanning === true
    readonly property bool busy: { for (var i = 0; i < transfers.length; i++) if (isActive(transfers[i])) return true; return false; }
    // overall progress of the running transfers, 0..1 (-1 = none running)
    readonly property real progress: {
        var d = 0, t = 0;
        for (var i = 0; i < transfers.length; i++) if (isActive(transfers[i])) { d += transfers[i].done; t += transfers[i].total; }
        return t > 0 ? d / t : (busy ? 0 : -1);
    }
    signal incoming()                       // a device asks to send something: the menu bar opens the popover

    function isActive(t) { return ["waiting", "asking", "sending", "receiving"].indexOf(t.state) >= 0; }
    function sizeText(b) {
        if (b < 1024) return b + " B";
        if (b < 1048576) return Math.round(b / 1024) + " KB";
        if (b < 1073741824) return (b / 1048576).toFixed(b < 10485760 ? 1 : 0) + " MB";
        return (b / 1073741824).toFixed(1) + " GB";
    }
    function stateText(t) {
        switch (t.state) {
        case "waiting": return I18n.tr("Waiting…");
        case "asking": return I18n.tr("Waiting for ") + t.peer + I18n.tr(" to accept…");
        case "sending": case "receiving": return sizeText(t.done) + I18n.tr(" of ") + sizeText(t.total);
        case "done": return t.dir === "in" ? I18n.tr("Saved to ") + folderLabel() : I18n.tr("Sent");
        case "declined": return I18n.tr("Declined");
        case "cancelled": return I18n.tr("Cancelled");
        }
        return t.error || I18n.tr("Failed");
    }
    function folderLabel() { return folder.indexOf(home + "/") === 0 ? folder.slice(home.length + 1) : folder; }
    function deviceGlyph(type) { return type === "mobile" ? "iphone" : (type === "laptop" || type === "desktop" ? "monitor" : (type === "web" ? "wifi" : "iphone")); }

    // ── the helper ──
    Process {
        id: daemonProc
        running: root.enabled
        stdinEnabled: true
        command: ["python3", root.tool, "daemon", "--name", root.deviceName, "--dir", root.folder, "--mode", root.mode]
        stdout: SplitParser {
            onRead: d => {
                var line = String(d).trim();
                if (line === "") return;
                try {
                    var prev = root.st.request ? root.st.request.id : "";
                    root.st = JSON.parse(line);
                    if (root.st.request && root.st.request.id !== prev) root.incoming();
                } catch (e) { }
            }
        }
        // the helper is missing (MacShell installed without it) or crashed: try again a bit later
        onExited: (code, status) => { root.st = ({}); if (root.enabled) retryT.restart(); }
    }
    Timer { id: retryT; interval: 8000; onTriggered: if (root.enabled && !daemonProc.running) daemonProc.running = true }
    onEnabledChanged: if (!enabled) st = ({})

    function cmd(o) { if (daemonProc.running) daemonProc.write(JSON.stringify(o) + "\n"); }
    onModeChanged: cmd({ cmd: "mode", mode: mode })
    onDeviceNameChanged: nameT.restart()
    Timer { id: nameT; interval: 700; onTriggered: root.cmd({ cmd: "name", name: root.deviceName }) }    // typed in Settings: send once it settles
    onFolderChanged: cmd({ cmd: "dir", dir: folder })

    // ── actions ──
    function scan() { cmd({ cmd: "scan" }); }
    function accept(id) { cmd({ cmd: "accept", id: id }); }
    function decline(id) { cmd({ cmd: "decline", id: id }); }
    function cancel(id) { cmd({ cmd: "cancel", id: id }); }
    function forget(id) { cmd({ cmd: "forget", id: id }); }
    function sendFiles(fp, paths) { if (fp && paths && paths.length) cmd({ cmd: "send", to: fp, files: paths }); }
    // drag & drop: file:// URLs → paths
    function sendUrls(fp, urls) {
        var p = [];
        for (var i = 0; i < urls.length; i++) {
            var u = String(urls[i]);
            if (u.indexOf("file://") === 0) p.push(decodeURIComponent(u.slice(7)));
        }
        sendFiles(fp, p);
    }
    function openFolder() { Quickshell.execDetached(["xdg-open", folder]); }
    function openFile(path) { Quickshell.execDetached(["xdg-open", path]); }
    readonly property string localsendUrl: "https://localsend.org"
    function openLocalSendSite() { Quickshell.execDetached(["xdg-open", localsendUrl]); }

    // file picker (zenity, else kdialog) → send to the device
    property string pickFor: ""
    readonly property bool picking: pickProc.running
    function pickAndSend(fp) {
        if (pickProc.running) return;
        pickFor = fp;
        pickProc.running = true;
    }
    Process {
        id: pickProc
        command: ["sh", "-c",
            "if command -v zenity >/dev/null; then zenity --file-selection --multiple --separator='\n' --title=\"$1\"; " +
            "elif command -v kdialog >/dev/null; then kdialog --multiple --separate-output --getopenfilename \"$HOME\"; fi",
            "sh", I18n.tr("Send with BananaDrop")]
        stdout: StdioCollector {
            onStreamFinished: {
                var p = text.split("\n").filter(function (x) { return x.trim() !== ""; });
                if (p.length) root.sendFiles(root.pickFor, p);
            }
        }
    }

    // ── setup check (Settings) ──
    property var check: null
    readonly property bool checking: checkProc.running
    function runCheck() { if (!checkProc.running) checkProc.running = true; }
    Process {
        id: checkProc
        command: ["sh", "-c", "[ -x \"$1\" ] || { echo '{\"toolMissing\":true}'; exit 0; }; python3 \"$1\" check", "sh", root.tool]
        stdout: StdioCollector {
            onStreamFinished: { try { root.check = JSON.parse(text); } catch (e) { root.check = { error: text.trim() }; } }
        }
    }
    // the PC's own name, the default device name
    Process {
        running: true
        command: ["sh", "-c", "cat /etc/hostname 2>/dev/null || uname -n"]
        stdout: StdioCollector { onStreamFinished: { var n = text.trim(); if (n !== "") root.defaultName = n; } }
    }

    IpcHandler {
        target: "bananadrop"
        function status(): string { return JSON.stringify({ enabled: root.enabled, running: root.running, state: root.st }); }
        function scan(): void { root.scan(); }
        function accept(): void { if (root.request) root.accept(root.request.id); }      // the request being asked now
        function decline(): void { if (root.request) root.decline(root.request.id); }
        function mode(m: string): void { if (root.bar && ["off", "contacts", "everyone"].indexOf(m) >= 0) root.bar.bdMode = m; }
        function enable(on: bool): void { if (root.bar) root.bar.setBdOn(on); }
        function send(device: string, path: string): string {
            for (var i = 0; i < root.devices.length; i++) {
                var d = root.devices[i];
                if (d.fp === device || d.alias.toLowerCase() === device.toLowerCase()) { root.sendFiles(d.fp, [path]); return "sending to " + d.alias; }
            }
            return "no such device";
        }
    }
}
