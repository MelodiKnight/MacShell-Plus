// MacBattery — battery warning popup: a card that drops from under the menu bar when the battery runs low.
//
//   20 %  Low Battery        leaves by itself after 12 s (not while the pointer is on it)
//   10 %  Battery Very Low   stays until dismissed or plugged in
//    5 %  Battery Critical   the same, in red with a pulse
//
// Each level warns once per discharge. Plugging in turns an open card into "Charging", then it leaves.
// Switch: System Settings → Battery → Low battery warnings (`batteryWarnings` in MacBar's settings).
//
//   qs -c MacShell ipc call battery test 10     preview a level (test 100 = the charging card)
//   qs -c MacShell ipc call battery close
//   qs -c MacShell ipc call battery saver true|false     Battery Saver (the power-saver profile)
//
// Blur (optional):  hl.layer_rule({ name = "macbattery", match = { namespace = "macbattery" }, blur = true, ignore_alpha = 0.3, no_anim = true })
//
// Local addition (not part of upstream MacShell): kept across updates by macshell-custom.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.UPower
import "I18n.js" as I18n

Scope {
    id: root

    property var hub: null
    property var bar: null

    readonly property var levels: [5, 10, 20]      // most urgent first
    readonly property bool enabled: bar ? bar.batteryWarnings : true

    readonly property bool hasBattery: bar ? bar.hasBattery : false
    readonly property int pct: bar ? bar.batPct : 100
    readonly property bool plugged: !UPower.onBattery

    readonly property bool dark: bar ? bar.panelDarkMode : true
    readonly property color accent: bar ? bar.accent : "#0A84FF"
    readonly property string fam: bar ? bar.fontFamily : "Open Runde"
    readonly property string boldFam: bar ? bar.fontForWeight(Font.DemiBold, fam) : fam
    readonly property bool reduceMotion: bar ? (bar.reduceMotion || bar.gaming) : false
    readonly property color fg: dark ? "#FFFFFF" : "#1D1D1F"
    readonly property color fg2: dark ? Qt.rgba(1, 1, 1, 0.66) : Qt.rgba(0, 0, 0, 0.58)

    // ── what the card shows ──
    property bool opened: false
    property int level: 20                // the level that raised it
    property bool chargingCard: false
    property int testPct: -1              // >= 0: a preview from the IPC, with a made-up percentage
    property bool hovered: false
    readonly property bool saver: bar ? bar.batterySaver : false
    property var target: null             // the screen it is on
    readonly property int shownPct: testPct >= 0 ? testPct : pct
    readonly property color tone: chargingCard ? "#30D158" : saver && level > 5 ? (dark ? "#FFD60A" : "#E0A800") : (level <= 10 ? "#FF453A" : "#FF9F0A")

    readonly property string title: chargingCard ? I18n.tr("Charging")
        : level <= 5 ? I18n.tr("Battery Critical") : level <= 10 ? I18n.tr("Battery Very Low") : I18n.tr("Low Battery")
    readonly property string message: {
        if (chargingCard) return I18n.tr("Power adapter connected.");
        var s = level <= 5 ? I18n.tr("Plug in now or save your work. Your computer will turn off soon.")
              : level <= 10 ? I18n.tr("Connect your charger soon.") : I18n.tr("Your battery is running low.");
        var t = testPct < 0 && bar && bar.bat ? bar.bat.timeToEmpty : 0;
        if (t >= 60) {
            var h = Math.floor(t / 3600), m = Math.floor(t % 3600 / 60);
            s += " " + I18n.tr("About") + " " + (h > 0 ? h + " h " : "") + m + I18n.tr(" min remaining") + ".";
        }
        return s;
    }

    // ── when to warn ──
    property int warned: 100              // lowest level already announced since the last charge
    property bool ready: false            // UPower needs a moment after start
    Timer { interval: 4000; running: true; onTriggered: { root.ready = true; root.check(); } }
    onPctChanged: check()
    onPluggedChanged: check()
    onHasBatteryChanged: check()
    onEnabledChanged: { if (!enabled && testPct < 0) close(); check(); }

    function levelOf(p) {
        for (var i = 0; i < levels.length; i++) if (p <= levels[i]) return levels[i];
        return 100;
    }
    function check() {
        if (!ready || !hasBattery) return;
        if (plugged) {
            warned = 100;
            if (opened && testPct < 0 && !chargingCard) { chargingCard = true; leaveT.restart(); }
            return;
        }
        if (opened && testPct < 0 && chargingCard) close();     // unplugged again
        if (!enabled) return;
        var l = levelOf(pct);
        if (l < warned) { warned = l; show(l, -1); }
    }
    function show(l, fake) {
        testPct = fake;
        level = l;
        chargingCard = false;
        if (!opened) target = focusedScreen();
        saverDone.stop();
        opened = true;
        leaveT.restart();
        // MacShell's own sound set when it is installed, otherwise the system's warning sound
        if (bar && bar.uiSounds && !bar.gaming)
            Quickshell.execDetached(["sh", "-c", "f=\"$1/glass.wav\"; [ -f \"$f\" ] || f=/usr/share/sounds/freedesktop/stereo/dialog-warning.oga; exec pw-play --volume=\"$2\" \"$f\"",
                                     "sh", bar.soundDir, l <= 10 ? "1.0" : "0.7"]);
    }
    function close() { opened = false; leaveT.stop(); }
    function focusedScreen() {
        var s = Quickshell.screens, m = Hyprland.focusedMonitor;
        for (var i = 0; i < s.length; i++) if (m && s[i].name === m.name) return s[i];
        return s.length ? s[0] : null;
    }
    // the card stays a moment after switching it on, so the battery is seen turning yellow
    function toggleSaver() {
        if (!bar) return;
        var on = !saver;
        bar.setBatterySaver(on);
        if (on) saverDone.restart(); else { saverDone.stop(); leaveT.restart(); }
    }
    Timer { id: saverDone; interval: 1600; onTriggered: root.close() }

    Timer {
        id: leaveT
        interval: root.chargingCard ? 2500 : 12000
        onTriggered: {
            if (root.hovered) { restart(); return; }
            if (root.chargingCard || root.level > 10) root.close();
        }
    }
    IpcHandler {
        target: "battery"
        function test(percent: int): void {
            var l = root.levelOf(percent);
            root.show(l === 100 ? 20 : l, Math.max(0, Math.min(100, percent)));
            if (l === 100) { root.chargingCard = true; leaveT.restart(); }
        }
        function close(): void { root.close(); }
        function saver(on: bool): void { if (root.bar) root.bar.setBatterySaver(on); }
        function status(): string {
            return "percent=" + root.pct + " plugged=" + root.plugged + " enabled=" + root.enabled + " warned=" + root.warned + " open=" + root.opened + " saver=" + root.saver;
        }
    }

    component PillButton: Rectangle {
        id: pb
        property string label: ""
        property bool primary: false
        property bool lit: false           // yellow: the thing it switches is on
        signal clicked()
        width: pbText.implicitWidth + 28; height: 28; radius: 14
        color: lit ? "#FFD60A" : primary ? root.accent : (root.dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(0, 0, 0, 0.08))
        opacity: pbMa.pressed ? 0.65 : (pbMa.containsMouse ? 0.85 : 1)
        Text {
            id: pbText
            anchors.centerIn: parent
            text: pb.label
            color: pb.lit ? "#1D1D1F" : pb.primary ? "#FFFFFF" : root.fg
            font.family: root.boldFam; font.pixelSize: 12
        }
        MouseArea { id: pbMa; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pb.clicked() }
    }

    PanelWindow {
        id: win
        property real vis: 0               // 0 → 1 drop-in
        readonly property real margin: 48  // room for the shadow
        readonly property real restY: (root.bar ? root.bar.barH : 28) + 12

        screen: root.target
        visible: root.opened || vis > 0.001
        color: "transparent"
        anchors.top: true                  // only the top edge: the layer is centred
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: card.width + margin * 2
        implicitHeight: restY + card.height + margin
        WlrLayershell.namespace: "macbattery"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        mask: Region { item: card }        // clicks beside the card go to the window below

        Connections {
            target: root
            function onOpenedChanged() {
                if (root.opened) { outAnim.stop(); inAnim.restart(); }
                else { inAnim.stop(); outAnim.restart(); }
            }
        }
        NumberAnimation { id: inAnim; target: win; property: "vis"; to: 1; duration: root.reduceMotion ? 0 : 420; easing.type: Easing.OutBack; easing.overshoot: 1.0 }
        NumberAnimation { id: outAnim; target: win; property: "vis"; to: 0; duration: root.reduceMotion ? 0 : 220; easing.type: Easing.InCubic }

        Item {
            id: card
            width: 390
            height: Math.max(84, body.implicitHeight + 32)
            x: win.margin
            y: win.restY - (1 - win.vis) * (height + win.restY)
            opacity: Math.max(0, Math.min(1, win.vis * 1.4))

            HoverHandler { onHoveredChanged: root.hovered = hovered }

            RectangularShadow {
                anchors.fill: bg
                radius: bg.radius; blur: 32; offset.y: 8
                color: Qt.rgba(0, 0, 0, root.dark ? 0.42 : 0.20)
            }
            Rectangle {
                id: bg
                anchors.fill: parent
                radius: 24
                color: root.dark ? Qt.rgba(0.12, 0.12, 0.14, 0.78) : Qt.rgba(0.97, 0.97, 0.98, 0.82)
                border.width: 1
                border.color: root.dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.80)
            }
            // critical: a red edge that breathes
            Rectangle {
                id: edge
                anchors.fill: parent
                radius: bg.radius
                visible: root.level <= 5 && !root.chargingCard
                color: Qt.rgba(1, 0.27, 0.23, 0.10)
                border.width: 1.5; border.color: "#FF453A"
                SequentialAnimation on opacity {
                    running: edge.visible && win.visible && !root.reduceMotion
                    loops: Animation.Infinite
                    onRunningChanged: if (!running) edge.opacity = 1
                    NumberAnimation { to: 0.35; duration: 900; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1; duration: 900; easing.type: Easing.InOutSine }
                }
            }

            // ── the battery ──
            Column {
                id: gauge
                x: 20
                anchors.verticalCenter: parent.verticalCenter
                spacing: 7
                Item {
                    width: 58; height: 28
                    Rectangle {
                        id: shell
                        width: 53; height: 28; radius: 8.5
                        color: "transparent"
                        border.width: 2; border.color: root.fg2
                        Rectangle {
                            x: 4; y: 4
                            width: Math.max(5, (parent.width - 8) * Math.min(1, root.shownPct / 100))
                            height: parent.height - 8
                            radius: Math.min(5, width / 2)
                            color: root.tone
                            Behavior on color { ColorAnimation { duration: 250 } }
                        }
                    }
                    Rectangle { x: 55; y: 9; width: 3; height: 10; radius: 1.5; color: root.fg2 }
                }
                Text {
                    width: 53
                    horizontalAlignment: Text.AlignHCenter
                    text: root.shownPct + "%"
                    color: root.tone
                    font.family: root.boldFam; font.pixelSize: 15
                }
            }

            // ── the words ──
            Column {
                id: body
                anchors { left: gauge.right; leftMargin: 18; right: parent.right; rightMargin: 20; verticalCenter: parent.verticalCenter }
                spacing: 3
                Text {
                    width: parent.width
                    text: root.title
                    color: root.fg
                    elide: Text.ElideRight
                    font.family: root.boldFam; font.pixelSize: 15
                }
                Text {
                    width: parent.width
                    text: root.message
                    color: root.fg2
                    wrapMode: Text.WordWrap
                    font.family: root.fam; font.pixelSize: 13
                }
                Item { width: 1; height: 6; visible: buttons.visible }
                Row {
                    id: buttons
                    visible: !root.chargingCard
                    spacing: 8
                    PillButton {
                        primary: true
                        lit: root.saver
                        label: root.saver ? I18n.tr("Battery Saver On") : I18n.tr("Turn On Battery Saver")
                        onClicked: root.toggleSaver()
                    }
                    PillButton { label: I18n.tr("Dismiss"); onClicked: root.close() }
                }
            }
        }
    }
}
