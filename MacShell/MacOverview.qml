// MacOverview — workspace overview (end4-pC's Super+Tab overview, in MacShell's look).
//
//   qs -c MacShell ipc call overview toggle | open | close
//
// A grid of workspaces (rows × columns, the group that holds the active workspace) with live previews of their windows.
//   * click a workspace → go to it            * click a window → focus it         * middle-click a window → close it
//   * drag a window onto another workspace → move it there
//   * arrows / Enter → pick a workspace       * Esc / click outside / Super+Tab → close
//   * just start typing → the overview closes and Spotlight opens with what you typed
//
// Blur (optional):  hl.layer_rule({ name = "macoverview", match = { namespace = "macoverview" }, blur = true, ignore_alpha = 0.3, no_anim = true })
//
// Local addition (not part of upstream MacShell): re-add after MacShell updates if it is overwritten.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root

    property var hub: null
    property var bar: null

    // layout (same defaults as end4-pC's overview: 2 × 5, 0.18 of the screen)
    property int rows: 2
    property int columns: 5
    property real cellScale: 0.18

    property bool opened: false
    // rebuilt from Hyprland's IPC data while the overview is open
    property var wins: []
    property var winMap: ({})        // address → data
    property var winKeys: []          // addresses (plain strings: the Repeater keeps each window's delegate across refreshes)
    property var mons: ({})
    property int tick: 0

    readonly property bool dark: bar ? bar.panelDarkMode : true
    readonly property color accent: bar ? bar.accent : "#0A84FF"
    readonly property string fam: bar ? bar.fontFamily : "Open Runde"
    readonly property string boldFam: hub ? hub.boldFontFamily : fam
    readonly property bool reduceMotion: bar ? bar.reduceMotion : false
    readonly property color fg: dark ? "#FFFFFF" : "#1D1D1F"
    readonly property color fg2: dark ? Qt.rgba(1, 1, 1, 0.62) : Qt.rgba(0, 0, 0, 0.55)

    // the overview only shows on the display that has focus when it opens (empty = all, e.g. no Hyprland data yet)
    property string openMon: ""
    function open() {
        if (opened) return;
        openMon = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        refresh();
        if (hub && hub.refreshWallpaper) hub.refreshWallpaper();
        opened = true;
    }
    function close() { opened = false; }
    // keep Spotlight's window mapped (hidden, no input) while the overview is open, so typing shows it at once instead of
    // waiting for a new surface to be created
    onOpenedChanged: if (bar && bar.spotWarm !== undefined) bar.spotWarm = opened
    function toggle() { if (opened) close(); else open(); }

    function dispatch(s) { Hyprland.dispatch(s); }
    // Switch only once the overview is gone: when its layer unmaps under the pointer, Hyprland refocuses the last window, and that
    // pulled a click on another (empty) desktop straight back to the old one.
    property string pendingCmd: ""
    function closeThen(cmd) { pendingCmd = cmd; close(); pendT.restart(); }
    Timer { id: pendT; interval: root.reduceMotion ? 60 : 200; onTriggered: { var c = root.pendingCmd; root.pendingCmd = ""; if (c !== "") root.dispatch(c); } }
    function goWorkspace(ws) { closeThen("hl.dsp.focus({ workspace = " + ws + " })"); }
    function focusWindow(addr) { closeThen('hl.dsp.focus({ window = "address:0x' + addr + '" })'); }
    function closeWindow(addr) {
        var go = function () { root.dispatch('hl.dsp.window.close({ window = "address:0x' + addr + '" })'); };
        if (hub && hub.closeQuietly) hub.closeQuietly(go); else go();
    }
    // Put window `addr` on side `dir` (l / r / u / d) of window `target` (any workspace). Done in ONE Lua call: focus the target, take the
    // window out (to a hidden special workspace), preselect the side, put it back next to the target, give focus back. Hyprland's
    // animations are off for that instant, so the desktop never visibly switches.
    function placeWindow(addr, target, dir, ws) {
        dispatch("function() "
            + "local anim = hl.get_config('animations.enabled'); local p = hl.get_active_window(); "
            + "hl.config({ animations = { enabled = false } }); "
            + "hl.dispatch(hl.dsp.focus({ window = 'address:0x" + target + "' })); "
            + "hl.dispatch(hl.dsp.window.move({ workspace = 'special:macovtmp', follow = false, window = 'address:0x" + addr + "' })); "
            + "hl.dispatch(hl.dsp.layout('preselect " + dir + "')); "
            + "hl.dispatch(hl.dsp.window.move({ workspace = '" + ws + "', follow = false, window = 'address:0x" + addr + "' })); "
            + "if p then hl.dispatch(hl.dsp.focus({ window = 'address:' .. p.address })) end; "
            + "hl.config({ animations = { enabled = anim } }) end");
        refreshSoon.restart();
    }
    function moveWindow(addr, ws) { dispatch('hl.dsp.window.move({ workspace = ' + ws + ', follow = false, window = "address:0x' + addr + '" })'); refreshSoon.restart(); }
    // first printable key: hand over to Spotlight with what was typed
    // The overview keeps the keyboard for a moment while Spotlight maps (`handing`): keys typed in that gap are passed on to
    // Spotlight instead of landing in the window underneath.
    property bool handing: false
    function toSpotlight(text) {
        if (!bar || !bar.spotSearch) { close(); return; }
        if (handing) { bar.spotType(text); handT.restart(); return; }
        handing = true;
        bar.spotSearch(text);          // first: Spotlight's window is already mapped (spotWarm), so it shows on the next frame
        opened = false;
        handT.restart();
    }
    Timer { id: handT; interval: 350; onTriggered: root.handing = false }

    function refresh() {
        try { Hyprland.refreshMonitors(); Hyprland.refreshToplevels(); } catch (e) { }
        rebuildT.restart();
    }
    function rebuild() {
        var ms = {}, mv = Hyprland.monitors.values, i, o;
        for (i = 0; i < mv.length; i++) { o = mv[i].lastIpcObject; if (o && o.name !== undefined) ms[o.id] = o; }
        var out = [], ts = Hyprland.toplevels.values;
        for (i = 0; i < ts.length; i++) {
            o = ts[i].lastIpcObject;
            if (!o || !o.at || !o.size || !o.workspace) continue;
            if (o.workspace.id <= 0 || o.workspace.id > 1000) continue;        // special / lock-screen workspaces
            if (o.mapped === false || o.hidden === true) continue;
            out.push({ tl: ts[i], addr: String(ts[i].address).replace(/^0x/, ""), ws: o.workspace.id, mon: o.monitor,
                       x: o.at[0], y: o.at[1], w: o.size[0], h: o.size[1], floating: !!o.floating, fs: o.fullscreen ? 1 : 0,
                       cls: o["class"] || o.initialClass || "", title: o.title || "" });
        }
        // tiled first, then floating, then fullscreen: drawn in that order (later = on top)
        out.sort(function (a, b) { return (a.floating + a.fs * 2) - (b.floating + b.fs * 2); });
        var map = {}, keys = [];
        for (i = 0; i < out.length; i++) { map[out[i].addr] = out[i]; keys.push(out[i].addr); }
        mons = ms;
        winMap = map;
        wins = out;
        winKeys = keys;
        tick++;
    }
    Timer { id: rebuildT; interval: 70; onTriggered: root.rebuild() }
    Timer { id: refreshSoon; interval: 120; onTriggered: root.refresh() }
    // a second pass: IPC answers arrive after the first read
    Timer { interval: 250; running: root.opened; repeat: true; onTriggered: root.refresh() }
    Connections {
        target: Hyprland
        enabled: root.opened
        function onRawEvent(event) {
            var n = event.name;
            if (n === "openwindow" || n === "closewindow" || n.indexOf("movewindow") === 0 || n.indexOf("workspace") === 0
                || n === "changefloatingmode" || n === "fullscreen") refreshSoon.restart();
        }
    }

    function iconFor(cls) {
        if (!cls) return Icons.path("application-x-executable");
        var e = null;
        try { e = DesktopEntries.heuristicLookup ? DesktopEntries.heuristicLookup(cls) : null; } catch (err) { e = null; }
        var nm = (e && e.icon) ? e.icon : cls.toLowerCase();
        if (nm.charAt(0) === "/") return "file://" + nm;
        return Icons.path(nm, "application-x-executable");
    }

    IpcHandler {
        target: "overview"
        function toggle(): void { root.toggle(); }
        function open(): void { root.open(); }
        function close(): void { root.close(); }
        function go(ws: int): void { root.goWorkspace(ws); }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: win
            required property var modelData
            screen: modelData

            readonly property var hmon: Hyprland.monitorFor(modelData)
            readonly property bool focusedHere: !Hyprland.focusedMonitor || Hyprland.focusedMonitor.name === modelData.name || Quickshell.screens.length === 1
            readonly property var mdata: { root.tick; return hmon ? (root.mons[hmon.id] || null) : null; }
            readonly property int activeWs: Math.max(1, Math.min(1000, hmon && hmon.activeWorkspace ? hmon.activeWorkspace.id : 1))
            readonly property int shown: root.rows * root.columns
            readonly property int group: Math.floor((activeWs - 1) / shown)
            property int sel: activeWs                 // keyboard selection
            property real vis: 0                       // 0 → 1 open animation
            readonly property bool openish: root.opened || vis > 0.001 || root.handing
            readonly property bool shownHere: root.openMon === "" || root.openMon === modelData.name || Quickshell.screens.length === 1

            visible: openish && shownHere
            color: "transparent"
            anchors { left: true; right: true; top: true; bottom: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "macoverview"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: ((root.opened || root.handing) && shownHere && focusedHere) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            Connections {
                target: root
                function onOpenedChanged() {
                    if (root.opened) { win.sel = win.activeWs; win.vis = 0; openAnim.restart(); keyCatcher.forceActiveFocus(); }
                    else { openAnim.stop(); closeAnim.restart(); }
                }
            }
            NumberAnimation { id: openAnim; target: win; property: "vis"; to: 1; duration: root.reduceMotion ? 0 : 260; easing.type: Easing.OutBack; easing.overshoot: 0.9 }
            NumberAnimation { id: closeAnim; target: win; property: "vis"; to: 0; duration: root.reduceMotion ? 0 : (root.handing ? 90 : 150); easing.type: root.handing ? Easing.OutCubic : Easing.InCubic }

            // ── geometry of one workspace cell (this screen, logical px, minus bars / reserved space) ──
            readonly property var res: mdata && mdata.reserved ? mdata.reserved : [0, 0, 0, 0]
            readonly property bool rot: mdata ? (mdata.transform % 2 === 1) : false
            readonly property real monW: mdata ? ((rot ? mdata.height : mdata.width) / mdata.scale) : modelData.width
            readonly property real monH: mdata ? ((rot ? mdata.width : mdata.height) / mdata.scale) : modelData.height
            readonly property real cellW: Math.round((monW - res[0] - res[2]) * root.cellScale)
            readonly property real cellH: Math.round((monH - res[1] - res[3]) * root.cellScale)
            readonly property real gap: 12
            readonly property real labelH: 24
            readonly property real strideX: cellW + gap
            readonly property real strideY: cellH + labelH + gap

            function wsAt(r, c) { return group * shown + r * root.columns + c + 1; }
            function rowOf(ws) { return Math.floor(((ws - 1) % shown) / root.columns); }
            function colOf(ws) { return (ws - 1) % root.columns; }
            function inGroup(ws) { return ws > group * shown && ws <= (group + 1) * shown; }
            // which workspace a point of the grid (gridItem coordinates) falls on, or -1
            function wsAtPoint(px, py) {
                var c = Math.floor(px / strideX), r = Math.floor(py / strideY);
                if (c < 0 || c >= root.columns || r < 0 || r >= root.rows) return -1;
                if (px - c * strideX > cellW || py - r * strideY > cellH + labelH) return -1;
                return wsAt(r, c);
            }
            property int dropWs: -1
            // dragging over another (tiled) window: which one, and which side of it the dragged window will take
            property var dropTarget: null
            property string dropSide: ""
            // the tiled window under a grid point (not `self`), and the side the point is nearest to: l / r / u / d
            function windowAt(px, py, self) {
                if (!self || self.d.floating || self.d.fs) return null;
                var best = null;
                for (var i = 0; i < winRep.count; i++) {
                    var it = winRep.itemAt(i);
                    if (!it || it === self || !it.visible || it.pinned || it.d.floating || it.d.fs) continue;
                    var bx = it.baseX, by = it.baseY, bw = it.width, bh = it.height;
                    if (px < bx || py < by || px > bx + bw || py > by + bh) continue;
                    if (!best || it.z > best.z) best = it;
                }
                if (!best) return null;
                var u = (px - best.baseX) / best.width - 0.5, v = (py - best.baseY) / best.height - 0.5;
                var side = Math.abs(u) > Math.abs(v) ? (u < 0 ? "l" : "r") : (v < 0 ? "u" : "d");
                return { item: best, side: side };
            }
            // the half of a window a drop on `side` will take
            function sideRect(it, side) {
                var x = it.baseX, y = it.baseY, w = it.width, h = it.height, g = 2;
                if (side === "l") return Qt.rect(x, y, w / 2 - g, h);
                if (side === "r") return Qt.rect(x + w / 2 + g, y, w / 2 - g, h);
                if (side === "u") return Qt.rect(x, y, w, h / 2 - g);
                return Qt.rect(x, y + h / 2 + g, w, h / 2 - g);
            }
            property string hoverTitle: ""
            property var hoverItem: null

            readonly property string wallpaper: {
                if (!root.bar || !root.bar.wallpaperFor) return "";
                root.hub ? root.hub.wallpaperMap : null;      // re-evaluate when the map changes
                var p = root.bar.wallpaperFor(modelData.name);
                return p !== "" ? "file://" + p : "";
            }

            Item {
                id: keyCatcher
                anchors.fill: parent
                focus: true
                Keys.onPressed: event => {
                    var k = event.key;
                    if (root.handing) {
                        if (k === Qt.Key_Backspace) root.bar.spotType("\b");
                        else if (event.text && event.text.charCodeAt(0) >= 32 && event.text.charCodeAt(0) !== 127) root.toSpotlight(event.text);
                        event.accepted = true;
                        return;
                    }
                    if (k === Qt.Key_Escape) { root.close(); event.accepted = true; return; }
                    if (k === Qt.Key_Return || k === Qt.Key_Enter) { root.goWorkspace(win.sel); event.accepted = true; return; }
                    var c = win.colOf(win.sel), r = win.rowOf(win.sel);
                    if (k === Qt.Key_Left)  { c = (c - 1 + root.columns) % root.columns; }
                    else if (k === Qt.Key_Right) { c = (c + 1) % root.columns; }
                    else if (k === Qt.Key_Up)    { r = (r - 1 + root.rows) % root.rows; }
                    else if (k === Qt.Key_Down)  { r = (r + 1) % root.rows; }
                    else {
                        // typing → Spotlight (ignore shortcuts: Ctrl / Alt / Super held)
                        var mods = event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier);
                        if (!mods && event.text && event.text.length > 0 && event.text.charCodeAt(0) >= 32 && event.text.charCodeAt(0) !== 127) {
                            root.toSpotlight(event.text);
                            event.accepted = true;
                        }
                        return;
                    }
                    win.sel = win.wsAt(r, c);
                    event.accepted = true;
                }
            }

            // the windows behind stay visible (no dim / blur over the screen); a click anywhere outside the panel closes
            Item {
                anchors.fill: parent
                MouseArea { anchors.fill: parent; enabled: root.opened; acceptedButtons: Qt.AllButtons; onPressed: root.close() }
            }

            // ── "type to search" hint above the panel ──
            Item {
                id: hint
                width: hintRow.width + 32; height: 36
                anchors.horizontalCenter: parent.horizontalCenter
                y: panel.y - height - 14
                opacity: Math.min(1, win.vis)
                Rectangle {
                    anchors.fill: parent; radius: height / 2
                    color: root.dark ? Qt.rgba(0.11, 0.11, 0.13, 0.72) : Qt.rgba(0.98, 0.98, 0.99, 0.80)
                    border.width: 1; border.color: root.dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.75)
                }
                Row {
                    id: hintRow
                    anchors.centerIn: parent
                    spacing: 9
                    Canvas {
                        width: 15; height: 15
                        anchors.verticalCenter: parent.verticalCenter
                        property color c: root.fg2
                        onCChanged: requestPaint()
                        onPaint: {
                            var g = getContext("2d"); g.reset();
                            g.strokeStyle = c; g.lineWidth = 1.8; g.lineCap = "round";
                            g.beginPath(); g.arc(6.2, 6.2, 4.8, 0, Math.PI * 2); g.stroke();
                            g.beginPath(); g.moveTo(9.8, 9.8); g.lineTo(13.8, 13.8); g.stroke();
                        }
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Type to search"
                        color: root.fg2
                        font.family: root.fam; font.pixelSize: 14
                    }
                }
            }

            // ── the panel ──
            Item {
                id: panel
                readonly property real pad: 18
                width: grid.width + pad * 2
                height: grid.height + pad * 2 - win.gap
                x: Math.round((win.width - width) / 2)
                y: Math.round(win.height * 0.42 - height / 2)
                transformOrigin: Item.Center
                scale: 0.92 + 0.08 * win.vis
                opacity: Math.min(1, win.vis * 1.4)

                RectangularShadow {
                    anchors.fill: bg
                    radius: bg.radius
                    blur: 40; spread: 0
                    offset.y: 12
                    color: Qt.rgba(0, 0, 0, root.dark ? 0.45 : 0.22)
                }
                Rectangle {
                    id: bg
                    anchors.fill: parent
                    radius: 26
                    color: root.dark ? Qt.rgba(0.12, 0.12, 0.14, 0.62) : Qt.rgba(0.97, 0.97, 0.98, 0.66)
                    border.width: 1
                    border.color: root.dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.80)
                }
                // swallow clicks on the panel's padding (they must not close it)
                MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }

                Item {
                    id: grid
                    x: panel.pad; y: panel.pad
                    width: root.columns * win.strideX - win.gap
                    height: root.rows * win.strideY

                    // workspace cells
                    Repeater {
                        model: root.rows * root.columns
                        Item {
                            id: cell
                            required property int index
                            readonly property int r: Math.floor(index / root.columns)
                            readonly property int c: index % root.columns
                            readonly property int ws: win.wsAt(r, c)
                            readonly property bool active: ws === win.activeWs
                            readonly property bool selected: ws === win.sel
                            readonly property bool dropHere: win.dropWs === ws
                            x: c * win.strideX; y: r * win.strideY
                            width: win.cellW; height: win.cellH + win.labelH

                            Item {
                                id: thumb
                                width: win.cellW; height: win.cellH
                                scale: cell.dropHere ? 1.05 : (cellMa.containsMouse ? 1.025 : 1)
                                Behavior on scale { enabled: !root.reduceMotion; NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
                                Rectangle {
                                    id: thumbMask
                                    anchors.fill: parent; radius: 12; visible: false
                                    layer.enabled: true
                                }
                                Item {
                                    anchors.fill: parent
                                    layer.enabled: true
                                    layer.effect: MultiEffect { maskEnabled: true; maskSource: thumbMask; maskThresholdMin: 0.5; maskSpreadAtMin: 1.0 }
                                    Rectangle { anchors.fill: parent; color: root.dark ? Qt.rgba(1, 1, 1, 0.08) : Qt.rgba(0, 0, 0, 0.06) }
                                    Image {
                                        anchors.fill: parent
                                        source: win.wallpaper
                                        sourceSize.width: 480
                                        fillMode: Image.PreserveAspectCrop
                                        asynchronous: true; cache: true
                                        opacity: 0.9
                                    }
                                }
                                // big faint number (like end4's overview), only when the workspace has no windows
                                Text {
                                    anchors.centerIn: parent
                                    visible: { root.tick; for (var i = 0; i < root.wins.length; i++) if (root.wins[i].ws === cell.ws) return false; return true; }
                                    text: cell.ws
                                    color: Qt.rgba(1, 1, 1, 0.55)
                                    style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.25)
                                    font.family: root.boldFam; font.pixelSize: Math.round(win.cellH * 0.38)
                                }
                                Rectangle {
                                    anchors.fill: parent; anchors.margins: -3
                                    radius: 15
                                    color: "transparent"
                                    border.width: cell.active ? 3 : (cell.selected || cell.dropHere ? 2 : 0)
                                    border.color: cell.active ? root.accent : (root.dark ? Qt.rgba(1, 1, 1, 0.55) : Qt.rgba(0, 0, 0, 0.35))
                                    Behavior on border.width { NumberAnimation { duration: 120 } }
                                }
                                MouseArea {
                                    id: cellMa
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onClicked: root.goWorkspace(cell.ws)
                                    onContainsMouseChanged: if (containsMouse) win.sel = cell.ws
                                }
                            }
                            Text {
                                anchors.horizontalCenter: thumb.horizontalCenter
                                y: win.cellH + 5
                                text: "Desktop " + cell.ws
                                color: cell.active ? root.fg : root.fg2
                                font.family: cell.active ? root.boldFam : root.fam; font.pixelSize: 12
                            }
                        }
                    }

                    // drop preview: the half of the window under the pointer that the dragged window will take
                    Rectangle {
                        id: sidePreview
                        z: 950
                        readonly property rect r: win.dropTarget && win.dropSide !== "" ? win.sideRect(win.dropTarget, win.dropSide) : sidePreview.lastR
                        property rect lastR: Qt.rect(0, 0, 0, 0)
                        onRChanged: if (win.dropTarget) lastR = r
                        x: r.x; y: r.y; width: r.width; height: r.height
                        radius: 6
                        color: Qt.rgba(root.accent.r, root.accent.g, root.accent.b, 0.35)
                        border.width: 2; border.color: root.accent
                        opacity: win.dropTarget && win.dropSide !== "" ? 1 : 0
                        visible: opacity > 0
                        Behavior on opacity { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                        Behavior on x { enabled: sidePreview.opacity > 0.05 && !root.reduceMotion; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on y { enabled: sidePreview.opacity > 0.05 && !root.reduceMotion; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on width { enabled: sidePreview.opacity > 0.05 && !root.reduceMotion; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on height { enabled: sidePreview.opacity > 0.05 && !root.reduceMotion; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    }

                    // windows (one layer above all cells, so they can be dragged from one workspace to another)
                    Repeater {
                        id: winRep
                        model: ScriptModel { values: (root.opened || win.vis > 0.001) ? root.winKeys : [] }
                        Item {
                            id: wv
                            required property var modelData
                            // latest data for this window; kept when it vanishes from the list so the leave fade has something to show
                            property var last: null
                            readonly property var d: { var v = root.winMap[modelData]; if (v) last = v; return v || last || ({ ws: -1, x: 0, y: 0, w: 1, h: 1, mon: -1, floating: false, fs: 0, cls: "", title: "", addr: modelData }); }
                            readonly property bool here: win.inGroup(d.ws)
                            // this window's own monitor (it may be another screen with another size)
                            readonly property var wm: root.mons[d.mon] || win.mdata
                            readonly property var wres: wm && wm.reserved ? wm.reserved : [0, 0, 0, 0]
                            readonly property bool wrot: wm ? (wm.transform % 2 === 1) : false
                            readonly property real wmW: wm ? ((wrot ? wm.height : wm.width) / wm.scale) - wres[0] - wres[2] : win.monW
                            readonly property real wmH: wm ? ((wrot ? wm.width : wm.height) / wm.scale) - wres[1] - wres[3] : win.monH
                            readonly property real sx: win.cellW / Math.max(1, wmW)
                            readonly property real sy: win.cellH / Math.max(1, wmH)
                            readonly property real relX: Math.max(0, (d.x - (wm ? wm.x : 0) - wres[0]) * sx)
                            readonly property real relY: Math.max(0, (d.y - (wm ? wm.y : 0) - wres[1]) * sy)
                            readonly property real baseX: win.colOf(d.ws) * win.strideX + relX
                            readonly property real baseY: win.rowOf(d.ws) * win.strideY + relY
                            property real offX: 0
                            property real offY: 0
                            property bool dragging: false
                            // dropped on another workspace: glide to where it will land and wait there until Hyprland has moved it
                            property bool pinned: false
                            property real pinX: 0
                            property real pinY: 0
                            property int pinWs: -1
                            property real pinW: 0
                            property real pinH: 0
                            property bool pinSize: false
                            property string pinFrom: ""
                            function sig() { return d.ws + "," + d.x + "," + d.y + "," + d.w + "," + d.h; }
                            // Hyprland has moved it (workspace or place changed): let go of the pin, it slides into its real spot
                            onDChanged: if (pinned && sig() !== pinFrom) { pinned = false; pinSize = false; pinWs = -1; }
                            Timer { id: pinGiveUp; interval: 1500; onTriggered: { wv.pinned = false; wv.pinSize = false; } }
                            // appears with a small pop the first time the overview shows it
                            property bool born: false
                            Component.onCompleted: bornT.start()
                            Timer { id: bornT; interval: 16; onTriggered: wv.born = true }
                            readonly property bool anim: !root.reduceMotion && !dragging && born
                            visible: here || pinned
                            opacity: (born && root.winMap[modelData] !== undefined) ? 1 : 0
                            Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                            z: dragging ? 1000 : (pinned ? 900 : (d.floating ? 2 : 1) + d.fs * 2)
                            x: pinned ? pinX : baseX + offX
                            y: pinned ? pinY : baseY + offY
                            width: pinSize ? pinW : Math.max(8, Math.min(d.w * sx, win.cellW - relX))
                            height: pinSize ? pinH : Math.max(8, Math.min(d.h * sy, win.cellH - relY))
                            // lifted while dragged, a touch smaller over a workspace it can drop on
                            scale: dragging ? (win.dropTarget ? 0.8 : (win.dropWs > 0 ? 0.92 : 1.08)) : (wma.containsMouse ? 1.03 : 1)
                            Behavior on scale { enabled: !root.reduceMotion; NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.4 } }
                            Behavior on x { enabled: wv.anim; NumberAnimation { duration: 360; easing.type: Easing.OutQuint } }
                            Behavior on y { enabled: wv.anim; NumberAnimation { duration: 360; easing.type: Easing.OutQuint } }
                            Behavior on width { enabled: wv.anim; NumberAnimation { duration: 360; easing.type: Easing.OutQuint } }
                            Behavior on height { enabled: wv.anim; NumberAnimation { duration: 360; easing.type: Easing.OutQuint } }

                            // soft shadow under a lifted window
                            RectangularShadow {
                                anchors.fill: parent
                                radius: 6; blur: 24; offset.y: 8
                                color: Qt.rgba(0, 0, 0, 0.5)
                                opacity: wv.dragging ? 1 : 0
                                Behavior on opacity { NumberAnimation { duration: 180 } }
                            }

                            Rectangle { id: wMask; anchors.fill: parent; radius: 6; visible: false; layer.enabled: true }
                            Item {
                                anchors.fill: parent
                                layer.enabled: true
                                layer.effect: MultiEffect { maskEnabled: true; maskSource: wMask; maskThresholdMin: 0.5; maskSpreadAtMin: 1.0 }
                                Rectangle { anchors.fill: parent; color: root.dark ? Qt.rgba(0.16, 0.16, 0.18, 0.9) : Qt.rgba(0.94, 0.94, 0.95, 0.92) }
                                SafeCapture {
                                    anchors.fill: parent
                                    want: (root.opened && wv.here && wv.d.tl && wv.d.tl.wayland) ? wv.d.tl.wayland : null
                                    wantLive: root.opened && wv.here && !(root.hub && root.hub.previewHold)
                                    graceMs: 400
                                }
                                Rectangle {
                                    anchors.fill: parent
                                    color: wma.pressed ? Qt.rgba(0, 0, 0, 0.18) : (wma.containsMouse ? Qt.rgba(1, 1, 1, 0.10) : "transparent")
                                }
                            }
                            Rectangle {
                                anchors.fill: parent; radius: 6; color: "transparent"
                                border.width: wma.containsMouse ? 2 : 1
                                border.color: wma.containsMouse ? root.accent : Qt.rgba(1, 1, 1, 0.18)
                            }
                            Image {
                                readonly property real sz: Math.max(14, Math.min(40, Math.min(wv.width, wv.height) * 0.36))
                                width: sz; height: sz
                                anchors.centerIn: parent
                                source: root.iconFor(wv.d.cls)
                                sourceSize.width: 64; sourceSize.height: 64
                                smooth: true; mipmap: true; asynchronous: !String(source).startsWith("image://icon/")
                                layer.enabled: true
                                layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 0.6; shadowOpacity: 0.5; shadowVerticalOffset: 2 }
                            }
                            MouseArea {
                                id: wma
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                property real px: 0
                                property real py: 0
                                property bool moved: false
                                onContainsMouseChanged: {
                                    if (containsMouse) { win.hoverTitle = wv.d.title || wv.d.cls; win.hoverItem = wv; win.sel = wv.d.ws; }
                                    else if (win.hoverItem === wv) { win.hoverTitle = ""; win.hoverItem = null; }
                                }
                                // tracked in grid coordinates (not the window's own, which moves under the pointer): no jitter
                                property real sx0: 0
                                property real sy0: 0
                                onPressed: mouse => {
                                    var p = wv.mapToItem(grid, mouse.x, mouse.y);
                                    sx0 = p.x; sy0 = p.y; moved = false;
                                    wv.pinned = false;
                                }
                                onPositionChanged: mouse => {
                                    if (!pressed || !(pressedButtons & Qt.LeftButton)) return;
                                    var p = wv.mapToItem(grid, mouse.x, mouse.y);
                                    var dx = p.x - sx0, dy = p.y - sy0;
                                    if (!moved && Math.abs(dx) + Math.abs(dy) < 14) return;
                                    if (!moved) { moved = true; wv.dragging = true; win.hoverTitle = ""; }
                                    wv.offX = dx; wv.offY = dy;
                                    var t = win.wsAtPoint(p.x, p.y);
                                    var hit = win.windowAt(p.x, p.y, wv);
                                    win.dropTarget = hit ? hit.item : null;
                                    win.dropSide = hit ? hit.side : "";
                                    win.dropWs = hit ? hit.item.d.ws : ((t === wv.d.ws) ? -1 : t);
                                }
                                onReleased: mouse => {
                                    if (!wv.dragging) return;
                                    var t = win.dropWs, tg = win.dropTarget, side = win.dropSide;
                                    win.dropWs = -1; win.dropTarget = null; win.dropSide = "";
                                    if (tg && side !== "") {
                                        // dropped on a side of another window: glide into that half, then Hyprland re-tiles it there
                                        var r = win.sideRect(tg, side);
                                        wv.pinFrom = wv.sig();
                                        wv.pinX = wv.x; wv.pinY = wv.y; wv.pinW = wv.width; wv.pinH = wv.height; wv.pinWs = tg.d.ws;
                                        wv.pinned = true; wv.pinSize = true;
                                        wv.dragging = false;
                                        wv.offX = 0; wv.offY = 0;
                                        wv.pinX = r.x; wv.pinY = r.y; wv.pinW = r.width; wv.pinH = r.height;
                                        pinGiveUp.restart();
                                        root.placeWindow(wv.d.addr, tg.d.addr, side, tg.d.ws);
                                    } else if (t > 0 && t !== wv.d.ws) {
                                        wv.pinFrom = wv.sig();
                                        // freeze at the drop point, then glide to the same spot in the target workspace
                                        wv.pinX = wv.x; wv.pinY = wv.y; wv.pinWs = t;
                                        wv.pinned = true;
                                        wv.dragging = false;
                                        wv.offX = 0; wv.offY = 0;
                                        wv.pinX = win.colOf(t) * win.strideX + wv.relX;
                                        wv.pinY = win.rowOf(t) * win.strideY + wv.relY;
                                        pinGiveUp.restart();
                                        root.moveWindow(wv.d.addr, t);
                                    } else {
                                        // not dropped on another workspace: glide back home
                                        var dist = Math.abs(wv.offX) + Math.abs(wv.offY);
                                        wv.dragging = false;
                                        wv.offX = 0; wv.offY = 0;
                                        // a short wobble that went nowhere (touchpad click) still counts as a click
                                        if (dist < 40 && mouse.button === Qt.LeftButton) root.focusWindow(wv.d.addr);
                                    }
                                }
                                onClicked: mouse => {
                                    if (moved) return;
                                    if (mouse.button === Qt.MiddleButton) root.closeWindow(wv.d.addr);
                                    else root.focusWindow(wv.d.addr);
                                }
                            }
                        }
                    }
                }
            }

            // window title under the panel (like macOS Mission Control's label)
            Item {
                anchors.horizontalCenter: parent.horizontalCenter
                y: panel.y + panel.height + 14
                width: Math.min(titleText.implicitWidth + 28, panel.width)
                height: 30
                opacity: win.hoverTitle !== "" && !(win.hoverItem && win.hoverItem.dragging) ? Math.min(1, win.vis) : 0
                Behavior on opacity { NumberAnimation { duration: 120 } }
                Rectangle {
                    anchors.fill: parent; radius: height / 2
                    color: root.dark ? Qt.rgba(0.11, 0.11, 0.13, 0.78) : Qt.rgba(0.98, 0.98, 0.99, 0.85)
                    border.width: 1; border.color: root.dark ? Qt.rgba(1, 1, 1, 0.14) : Qt.rgba(1, 1, 1, 0.75)
                }
                Text {
                    id: titleText
                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, parent.width - 28)
                    elide: Text.ElideRight
                    text: win.hoverTitle
                    color: root.fg
                    font.family: root.fam; font.pixelSize: 13
                }
            }
        }
    }
}
