// MacScreens — second screen picker: duplicate the laptop screen on the other one, or extend the desktop onto it.
//
// Opened from the Control Center tile "Second Screen" or with Ctrl+Super+P. Pressing the keybind again moves to the other
// choice, as do the arrow keys and Tab; Enter applies, Esc or a click outside closes.
//
//   qs -c MacShell ipc call screens toggle                 the picker (again: next choice)
//   qs -c MacShell ipc call screens duplicate | extend     switch without the picker
//   qs -c MacShell ipc call screens status
//
// Nothing is written to the Hyprland config: the choice lasts until Hyprland reloads its config or the session ends.
//
// Blur (optional):  hl.layer_rule({ name = "macscreens", match = { namespace = "macscreens" }, blur = true, ignore_alpha = 0.3, no_anim = true })
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "I18n.js" as I18n

Scope {
    id: root

    property var hub: null
    property var bar: null

    readonly property bool dark: bar ? bar.panelDarkMode : true
    readonly property color accent: bar ? bar.accent : "#0A84FF"
    readonly property string fam: bar ? bar.fontFamily : "Open Runde"
    readonly property string boldFam: bar ? bar.fontForWeight(Font.DemiBold, fam) : fam
    readonly property bool reduceMotion: bar ? (bar.reduceMotion || bar.gaming) : false
    readonly property color fg: dark ? "#FFFFFF" : "#1D1D1F"
    readonly property color fg2: dark ? Qt.rgba(1, 1, 1, 0.66) : Qt.rgba(0, 0, 0, 0.58)

    // ── the screens, as Hyprland sees them ──
    // `monitors all`, because a screen that duplicates another one is missing from the plain list (and from Quickshell.screens)
    property var mons: []
    // the screen that gets duplicated: the laptop's own, else the main display from Settings, else the first one
    readonly property var source: {
        var i, dock = hub ? hub.dock : null, prim = dock && dock.displays ? dock.displays.primary : "";
        for (i = 0; i < mons.length; i++) if (/^(eDP|LVDS|DSI)/.test(mons[i].name)) return mons[i];
        for (i = 0; i < mons.length; i++) if (mons[i].name === prim) return mons[i];
        for (i = 0; i < mons.length; i++) if (mons[i].mirrorOf === "none") return mons[i];
        return null;
    }
    readonly property var others: mons.filter(function(m) { return root.source && m.name !== root.source.name; })
    readonly property bool hasSecond: others.length > 0
    readonly property bool duplicating: others.some(function(m) { return m.mirrorOf !== "none"; })
    readonly property string mode: !hasSecond ? "none" : duplicating ? "duplicate" : "extend"
    readonly property string stateText: !hasSecond ? I18n.tr("Not Connected") : duplicating ? I18n.tr("Duplicate") : I18n.tr("Extend")
    readonly property string secondName: {
        if (!hasSecond) return "";
        if (others.length > 1) return others.length + " " + I18n.tr("screens");
        return ((others[0].make || "") + " " + (others[0].model || "")).trim() || others[0].name;
    }

    function refresh() { if (listProc.running) again = true; else listProc.running = true; }
    property bool again: false
    Process {
        id: listProc
        running: true
        command: ["hyprctl", "-j", "monitors", "all"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.mons = JSON.parse(text).filter(function(m) { return !m.disabled; }); } catch (e) { }
                if (root.again) { root.again = false; Qt.callLater(root.refresh); return; }
                if (root.wanted !== "") { var w = root.wanted; root.wanted = ""; root.apply(w); }
            }
        }
    }
    Timer { id: soon; interval: 400; onTriggered: root.refresh() }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name.indexOf("monitoradded") === 0 || event.name.indexOf("monitorremoved") === 0 || event.name === "configreloaded") soon.restart();
        }
    }

    // ── switching ──
    property var before: ({})             // how an extended screen was set up before it became a duplicate
    // which side of the source it is on. Not its exact position: Hyprland places screens without a fixed position (usually the
    // laptop's) after the fixed ones, so the two would trade places
    function sideOf(m) {
        var sc = source, turned = m.transform % 2 === 1;
        if (m.x + (turned ? m.height : m.width) / m.scale <= sc.x + 1) return "auto-left";
        if (m.x >= sc.x + (sc.transform % 2 === 1 ? sc.height : sc.width) / sc.scale - 1) return "auto-right";
        return m.y < sc.y ? "auto-up" : "auto-down";
    }
    property string wanted: ""
    // reads the screens again first: moving a screen sends no event
    function switchTo(want) {
        if (!hasSecond) return false;
        wanted = want;
        refresh();
        return true;
    }
    function apply(want) {
        if (!source || !hasSecond) return;
        var dock = hub ? hub.dock : null, saved = dock && dock.displays && dock.displays.modes ? dock.displays.modes : {};
        var lua = [], keep = {}, k;
        for (k in before) keep[k] = before[k];
        for (var i = 0; i < others.length; i++) {
            var m = others[i], mirrored = m.mirrorOf !== "none";
            if ((want === "duplicate") === mirrored) continue;
            if (!mirrored) keep[m.name] = { mode: m.width + "x" + m.height + "@" + Number(m.refreshRate).toFixed(2), pos: sideOf(m), scale: m.scale, transform: m.transform };
            var s = keep[m.name] || { mode: saved[m.name] || "preferred", pos: "auto-right", scale: 1, transform: 0 };
            // mirror = "" is needed to stop duplicating: without the key Hyprland keeps the old value
            lua.push("hl.monitor({ output = " + JSON.stringify(m.name) + ", mode = " + JSON.stringify(s.mode) + ", position = " + JSON.stringify(s.pos)
                     + ", scale = " + s.scale + ", transform = " + s.transform + ", mirror = " + JSON.stringify(want === "duplicate" ? source.name : "") + " })");
        }
        before = keep;
        if (lua.length) Quickshell.execDetached(["hyprctl", "eval", lua.join(" ")]);
        soon.restart();
    }

    // ── the picker ──
    property bool opened: false
    property string pick: "extend"
    property var target: null             // the screen it is on
    function open() {
        refresh();
        pick = duplicating ? "duplicate" : "extend";
        target = focusedScreen();
        opened = true;
    }
    function close() { opened = false; }
    function other() { pick = pick === "duplicate" ? "extend" : "duplicate"; }
    function choose(want) {
        if (!hasSecond) return;
        pick = want;
        close();
        applyT.restart();
    }
    // once the card is gone: the screen it was on may be about to disappear
    Timer { id: applyT; interval: 260; onTriggered: root.switchTo(root.pick) }
    function focusedScreen() {
        var s = Quickshell.screens, m = Hyprland.focusedMonitor;
        for (var i = 0; i < s.length; i++) if (m && s[i].name === m.name) return s[i];
        return s.length ? s[0] : null;
    }
    // a screen was plugged in or out while the picker is open: show what is in use now
    onModeChanged: if (opened) pick = duplicating ? "duplicate" : "extend"

    IpcHandler {
        target: "screens"
        function toggle(): void { if (!root.opened) root.open(); else if (root.hasSecond) root.other(); else root.close(); }
        function close(): void { root.close(); }
        function duplicate(): string { return root.switchTo("duplicate") ? "ok" : "no second screen"; }
        function extend(): string { return root.switchTo("extend") ? "ok" : "no second screen"; }
        function status(): string {
            return "mode=" + root.mode + " source=" + (root.source ? root.source.name : "") + " second=" + root.others.map(function(m) { return m.name; }).join(",")
                 + " open=" + root.opened + " pick=" + root.pick;
        }
    }

    component Choice: Rectangle {
        id: ch
        property string want: ""
        property string label: ""
        property string hint: ""
        readonly property bool picked: root.pick === want && root.hasSecond
        width: 172; height: 148; radius: 18
        opacity: root.hasSecond ? 1 : 0.4
        color: picked ? Qt.rgba(root.accent.r, root.accent.g, root.accent.b, root.dark ? 0.26 : 0.16)
                      : (root.dark ? Qt.rgba(1, 1, 1, chMa.containsMouse ? 0.13 : 0.07) : Qt.rgba(0, 0, 0, chMa.containsMouse ? 0.09 : 0.045))
        border.width: picked ? 2 : 0
        border.color: root.accent
        Behavior on color { ColorAnimation { duration: root.reduceMotion ? 0 : 140 } }

        // two little screens: the same window on both, or one window reaching over both
        Row {
            id: pic
            anchors.horizontalCenter: parent.horizontalCenter
            y: 22
            spacing: 6
            Repeater {
                model: 2
                Rectangle {
                    id: scr
                    required property int index
                    width: 58; height: 38; radius: 6
                    color: "transparent"
                    border.width: 2; border.color: ch.picked ? root.accent : root.fg2
                    Rectangle {
                        readonly property bool dup: ch.want === "duplicate"
                        x: dup ? 15 : (scr.index === 0 ? 26 : 2)
                        y: 11
                        width: dup ? 28 : 30
                        height: 16
                        radius: dup ? 3 : 0
                        color: ch.picked ? root.accent : root.fg2
                    }
                }
            }
        }
        Text {
            id: chName
            anchors { top: pic.bottom; topMargin: 16; horizontalCenter: parent.horizontalCenter }
            text: ch.label
            color: root.fg
            font.family: root.boldFam; font.pixelSize: 14
        }
        Text {
            anchors { top: chName.bottom; topMargin: 2; left: parent.left; right: parent.right; margins: 8 }
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: ch.hint
            color: root.fg2
            font.family: root.fam; font.pixelSize: 11
        }
        MouseArea {
            id: chMa
            anchors.fill: parent
            enabled: root.hasSecond
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.choose(ch.want)
        }
    }

    PanelWindow {
        id: win
        property real vis: 0

        screen: root.target
        visible: root.opened || vis > 0.001
        color: "transparent"
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "macscreens"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

        Connections {
            target: root
            function onOpenedChanged() {
                if (root.opened) { outAnim.stop(); inAnim.restart(); }
                else { inAnim.stop(); outAnim.restart(); }
            }
        }
        NumberAnimation { id: inAnim; target: win; property: "vis"; to: 1; duration: root.reduceMotion ? 0 : 240; easing.type: Easing.OutCubic }
        NumberAnimation { id: outAnim; target: win; property: "vis"; to: 0; duration: root.reduceMotion ? 0 : 160; easing.type: Easing.InCubic }

        MouseArea { anchors.fill: parent; onClicked: root.close() }

        Item {
            id: card
            anchors.centerIn: parent
            width: 396
            height: body.implicitHeight + 40
            opacity: win.vis
            scale: 0.94 + 0.06 * win.vis
            focus: true
            Keys.onPressed: function(e) {
                if (e.key === Qt.Key_Escape) root.close();
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) { if (root.hasSecond) root.choose(root.pick); else root.close(); }
                else if (e.key === Qt.Key_Left) root.pick = "duplicate";
                else if (e.key === Qt.Key_Right) root.pick = "extend";
                else if (e.key === Qt.Key_Tab || e.key === Qt.Key_Backtab) root.other();
                else return;
                e.accepted = true;
            }

            RectangularShadow {
                anchors.fill: bg
                radius: bg.radius; blur: 36; offset.y: 10
                color: Qt.rgba(0, 0, 0, root.dark ? 0.45 : 0.22)
            }
            Rectangle {
                id: bg
                anchors.fill: parent
                radius: 28
                color: root.dark ? Qt.rgba(0.12, 0.12, 0.14, 0.78) : Qt.rgba(0.97, 0.97, 0.98, 0.82)
                border.width: 1
                border.color: root.dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.80)
                MouseArea { anchors.fill: parent }        // a click on the card itself does not close it
            }
            Column {
                id: body
                x: 20; y: 20
                width: parent.width - 40
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: I18n.tr("Second Screen")
                    color: root.fg
                    font.family: root.boldFam; font.pixelSize: 16
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: root.hasSecond ? root.secondName : I18n.tr("Connect a screen to duplicate or extend onto it.")
                    color: root.fg2
                    font.family: root.fam; font.pixelSize: 12
                }
                Item { width: 1; height: 16 }
                Row {
                    spacing: 12
                    Choice { want: "duplicate"; label: I18n.tr("Duplicate"); hint: I18n.tr("Same picture on both") }
                    Choice { want: "extend"; label: I18n.tr("Extend"); hint: I18n.tr("One desktop across both") }
                }
            }
        }
    }
}
