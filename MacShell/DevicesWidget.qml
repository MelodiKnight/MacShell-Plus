// macOS style Batteries widget for the iPhone and the AirPods, fed by Tether (MacTether.qml, Settings › iPhone & AirPods).
//   size:  "small" 158x158 · "medium" 338x158 · "large" 338x354   (macOS point sizes, times scaleF), like the Calendar widget
//   style: "liquid" (Liquid Glass) | "normal" (solid card)   ·   mode: "auto" | "light" | "dark"
//
//   small  : up to four battery rings (iPhone, left and right AirPod, case)
//   medium : the same rings in one row, each with its percentage underneath
//   large  : a list: icon, name, battery bar and percentage
//
// The card, the glass and the border are the Calendar widget's (CalendarWidget.qml); only the content differs.
// [MacShell Plus addition]
import QtQuick
import QtQuick.Effects
import "Fonts.js" as Fonts
import "I18n.js" as I18n

Item {
    id: w

    // ── data ──
    property var tt: null               // MacTether (hub.tether)
    property bool tetherOn: false       // Settings › iPhone & AirPods is on


    // ── look ──
    property string style: "liquid"
    property string size: "small"
    property string mode: "auto"        // "auto" | "light" | "dark"
    property real scaleF: 1.0
    property string fam: "Open Runde"
    property real screenX: x
    property real screenY: y

    // ── liquid glass inputs (the Appearance sliders) ──
    property bool glassReady: false     // liquidglass.frag.qsb compiled
    property url shaderUrl: ""
    property url wallUrl: ""
    property string wallVideo: ""        // animated wallpaper to play behind the glass ("" = none / real-time glass off)
    property bool wallPaused: false      // desktop covered / Game Mode: keep the decoder idle
    property real screenW: 1920
    property real screenH: 1080
    property real glassOpacity: 0.42    // Translucency
    property real glassBlur: 5          // Blur
    property real glassLiquid: 1.0      // Liquid strength
    property real glassRim: 0.45
    property color borderTint: "#8A9AB5"      // Control Center border colour
    property real glassGrain: 0.03
    property bool darkGlass: true       // the shell's Dark / Light setting (used by mode "auto")
    property bool preview: false        // inside the Settings gallery: no wallpaper, simplified glass

    // ── desktop edit mode ──
    property bool editing: false

    signal glassFailed()                // the shader did not compile / load → MacWidgets falls back to the frosted card

    readonly property bool isSmall: size === "small"
    readonly property bool isMedium: size === "medium"
    readonly property bool isLarge: size === "large"
    // Small / Medium are slightly enlarged; Large shares the widened footprint without stretching its vertical content.
    readonly property real s: scaleF * (isSmall ? 168 / 158 : (isMedium ? 358 / 338 : 1.0))
    readonly property real radiusPx: 28 * s
    readonly property bool glassOn: style === "liquid" && glassReady && !preview && wallUrl != ""
    width: (isSmall ? 158 : (isLarge ? 358 : 338)) * s
    height: (isLarge ? 354 : 168) * scaleF

    // ── light / dark ──
    readonly property bool dark: mode === "dark" || (mode !== "light" && darkGlass)
    readonly property color fg: dark ? Qt.rgba(1, 1, 1, 0.96) : Qt.rgba(0, 0, 0, 0.86)
    readonly property color fgSub: dark ? Qt.rgba(1, 1, 1, 0.55) : Qt.rgba(0, 0, 0, 0.45)
    readonly property color red: dark ? "#FF453A" : "#FF3B30"
    readonly property color line: dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.12)
    // glass tint: stronger than the Weather widget's, so black (light mode) / white (dark mode) text stays readable on any wallpaper
    readonly property real tint: Math.min(0.92, dark ? 0.06 + glassOpacity * 0.5 : 0.45 + glassOpacity * 0.9)


    // ───────────────────────── background ─────────────────────────
    // Normal: solid card
    Rectangle {
        anchors.fill: parent
        visible: w.style === "normal"
        radius: w.radiusPx
        gradient: Gradient {
            GradientStop { position: 0.0; color: w.dark ? "#3A3A3D" : "#FFFFFF" }
            GradientStop { position: 1.0; color: w.dark ? "#2A2A2D" : "#EFEFF3" }
        }
    }

    // Liquid fallback / gallery preview: frosted card (while the shader builds, if it fails, and in Settings)
    Rectangle {
        anchors.fill: parent
        visible: w.style === "liquid" && !w.glassOn
        radius: w.radiusPx
        gradient: Gradient {
            GradientStop { position: 0.0; color: w.dark ? Qt.rgba(0.22, 0.22, 0.25, 0.82) : Qt.rgba(1.0, 1.0, 1.0, 0.88) }
            GradientStop { position: 1.0; color: w.dark ? Qt.rgba(0.13, 0.13, 0.15, 0.82) : Qt.rgba(0.92, 0.92, 0.95, 0.88) }
        }
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, w.dark ? 0.10 : 0.35) }
                GradientStop { position: 0.6; color: Qt.rgba(1, 1, 1, 0.0) }
            }
        }
    }

    // Liquid Glass: wallpaper crop → blur → refraction shader (the same maths as the Dock and the Weather widget)
    Loader {
        id: glassLoader
        anchors.fill: parent
        active: w.glassOn
        sourceComponent: Item {
            id: gl
            // ── render once, then rest (saves GPU and RAM) ──
            // The wallpaper -> blur textures are captured when something changed (wallpaper, size, position, blur) and then left alone.
            // They only stream while an animated wallpaper plays inside the glass, or for a moment while the widget is moved / resized.
            property bool moving: false
            readonly property bool streaming: w.wallVideo !== "" || moving
            readonly property string capSig: [w.wallUrl, w.screenX, w.screenY, w.screenW, w.screenH, w.width, w.height, w.glassBlur, w.shaderUrl].join("|")
            onCapSigChanged: { moving = true; settle.restart(); }
            property int capStep: 0
            function recap() { capStep = 0; capTimer.restart(); }
            Timer { id: settle; interval: 450; onTriggered: { gl.moving = false; gl.recap(); } }
            Timer {
                id: capTimer
                interval: 60
                onTriggered: {
                    // two stages, in order: the wallpaper capture first, then the blur that reads it
                    if (gl.capStep === 0) bsrc.scheduleUpdate(); else blurred.scheduleUpdate();
                    gl.capStep++;
                    if (gl.capStep < 2) capTimer.restart();
                }
            }
            Component.onCompleted: recap()
            readonly property real margin: 72           // backdrop captured around the widget (blur + refraction reach)
            readonly property real padPx: 10            // shader item padding (soft shadow)
            readonly property real ds: w.glassBlur >= 8 ? 0.5 : 1.0
            readonly property real bn: Math.min(1.0, w.glassBlur * 1.4 * ds / 64.0)

            // the part of the wallpaper behind the widget, laid out exactly like the screen
            Item {
                id: backdrop
                width: w.width + 2 * (gl.padPx + gl.margin)
                height: w.height + 2 * (gl.padPx + gl.margin)
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "#2f6bff" }
                        GradientStop { position: 0.5; color: "#b44cff" }
                        GradientStop { position: 1.0; color: "#ff8a3d" }
                    }
                }
                Image {
                    x: -(w.screenX - gl.padPx - gl.margin)
                    y: -(w.screenY - gl.padPx - gl.margin)
                    width: w.screenW
                    height: w.screenH
                    source: w.wallUrl
                    onStatusChanged: if (status === Image.Ready) { gl.moving = true; settle.restart(); }
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: w.screenW
                    smooth: true
                }
                LiveWall {
                    x: -(w.screenX - gl.padPx - gl.margin)
                    y: -(w.screenY - gl.padPx - gl.margin)
                    width: w.screenW
                    height: w.screenH
                    video: w.wallVideo
                    live: w.wallVideo !== ""
                    paused: w.wallPaused
                }
            }
            ShaderEffectSource {
                id: bsrc
                sourceItem: backdrop
                hideSource: true
                live: gl.streaming
                visible: false
                textureSize: Qt.size(Math.max(1, Math.round(backdrop.width * gl.ds)),
                                     Math.max(1, Math.round(backdrop.height * gl.ds)))
            }
            MultiEffect {
                id: blurFx
                source: bsrc
                width: backdrop.width * gl.ds
                height: backdrop.height * gl.ds
                blurEnabled: true
                blurMax: 64
                blur: gl.bn
                autoPaddingEnabled: false
                visible: false
            }
            ShaderEffectSource {
                id: blurred
                sourceItem: blurFx
                live: gl.streaming
                visible: false
            }
            ShaderEffect {
                x: -gl.padPx
                y: -gl.padPx
                width: w.width + 2 * gl.padPx
                height: w.height + 2 * gl.padPx
                fragmentShader: w.shaderUrl
                onStatusChanged: if (status === ShaderEffect.Error) w.glassFailed()

                property variant src: blurred
                property vector2d itemSize: Qt.vector2d(width, height)
                property vector2d glassSize: Qt.vector2d(w.width, w.height)
                property vector2d srcSize: Qt.vector2d(backdrop.width, backdrop.height)
                property vector2d srcOffset: Qt.vector2d(gl.margin, gl.margin)
                property real pad: gl.padPx
                property real radius: w.radiusPx
                property real bezel: Math.min(Math.min(w.width, w.height) * 0.36, 26)
                property real thickness: 30 * w.glassLiquid
                property real dispersion: 0.06 * w.glassLiquid
                property real magnify: 0.08 * w.glassLiquid * Math.min(1, 90 / w.height)
                property real rim: w.glassRim
                property real grain: w.glassGrain * 0.15   // much finer / quieter than the Dock's noise
                property real blurPx: 1.0            // tiny residual smoothing; the real blur is the MultiEffect pre-pass
                property real tintMix: w.tint
                property real saturation: 1.25
                property real dark: w.dark ? 1 : 0   // this widget's own light / dark mode, not the shell's
                property real debug: 0
                property real shadowAmt: 0           // no drop shadow
                property real flatInner: 1           // no darker inner edge (needs the rebuilt liquidglass shader)
                property real rimTint: 1             // rim + border follow the glass's own colour
                property real ringW: 0               // the border is the Control Center CornerBorder below
            }
        }
    }

    // Control Center border (all styles)
    CornerBorder {
        z: 2
        anchors.fill: parent
        cornerR: w.radiusPx
        dark: w.dark
        tint: w.borderTint
        lineW: 0.8
    }


    // ───────────────────────── content ─────────────────────────
    readonly property real pad: 15 * s
    readonly property color green: "#30D158"

    // what to show: the iPhone, then each AirPod and the case when Tether reads them (else the AirPods as one)
    readonly property bool live: tetherOn && tt !== null && tt.daemon
    readonly property var items: {
        if (!live) return [];
        var t = tt, out = [];
        if (t.phonePaired) out.push({ k: "iphone", name: t.phoneName, v: t.phoneBattery, on: t.phoneConnected });
        if (t.podsPaired) {
            if (t.podsConnected && t.podsEnabled && (t.podsLeft >= 0 || t.podsRight >= 0)) {
                if (t.podsLeft >= 0) out.push({ k: "airpods", name: I18n.tr("Left AirPod"), v: t.podsLeft, on: true, tag: "L" });
                if (t.podsRight >= 0) out.push({ k: "airpods", name: I18n.tr("Right AirPod"), v: t.podsRight, on: true, tag: "R" });
            } else out.push({ k: "airpods", name: t.podsName, v: -1, on: t.podsConnected });
            if (t.podsConnected && t.podsCase >= 0) out.push({ k: "case", name: I18n.tr("Case"), v: t.podsCase, on: true });
        }
        return out.slice(0, 4);
    }
    function ringColor(it) { return it.v >= 0 && it.v <= 20 ? w.red : w.green; }

    // the device marks (same drawings as the menu bar's iphone / airpods / case glyphs)
    component DIcon: Canvas {
        id: di
        property string kind: "iphone"
        property color color: "white"
        onKindChanged: requestPaint(); onColorChanged: requestPaint(); onWidthChanged: requestPaint()
        onPaint: {
            var c = getContext("2d"); c.reset();
            var k = Math.min(width, height) / 18; c.scale(k, k);
            c.strokeStyle = color; c.fillStyle = color; c.lineWidth = 1.5; c.lineJoin = "round"; c.lineCap = "round";
            function rr(x, y, ww, hh, r) {
                c.beginPath(); c.moveTo(x + r, y); c.arcTo(x + ww, y, x + ww, y + hh, r); c.arcTo(x + ww, y + hh, x, y + hh, r);
                c.arcTo(x, y + hh, x, y, r); c.arcTo(x, y, x + ww, y, r); c.closePath();
            }
            if (di.kind === "iphone") { rr(4.9, 1.6, 8.2, 14.8, 2.3); c.stroke(); rr(7.5, 3.3, 3, 1.2, 0.6); c.fill(); }
            else if (di.kind === "case") { rr(3, 4.2, 12, 10.4, 3.4); c.stroke(); c.beginPath(); c.moveTo(3.4, 7.6); c.lineTo(14.6, 7.6); c.stroke(); c.beginPath(); c.arc(9, 11.4, 0.8, 0, Math.PI * 2); c.fill(); }
            else {
                for (var sd = -1; sd <= 1; sd += 2) {
                    var bx = 9 + sd * 4.0;
                    c.save(); c.translate(bx, 6.4); c.scale(1.0, 0.9); c.beginPath(); c.arc(0, 0, 3.0, 0, Math.PI * 2); c.restore(); c.fill();
                    rr(sd < 0 ? bx + 0.3 : bx - 2.2, 7.2, 1.9, 8.6, 0.95); c.fill();
                }
            }
        }
    }
    // one battery ring with the device inside
    component Ring: Item {
        id: rg
        property var it: null
        property real size: 54 * w.s
        width: size; height: size
        Canvas {
            anchors.fill: parent
            property real pct: rg.it && rg.it.v >= 0 ? rg.it.v : 0
            property color col: rg.it ? w.ringColor(rg.it) : w.green
            property color trk: w.line
            onPctChanged: requestPaint(); onColChanged: requestPaint(); onTrkChanged: requestPaint(); onWidthChanged: requestPaint()
            onPaint: {
                var c = getContext("2d"); c.reset();
                var lw = Math.max(3, 5 * w.s), r = width / 2 - lw / 2 - 1;
                c.lineWidth = lw; c.lineCap = "round";
                c.strokeStyle = trk; c.beginPath(); c.arc(width / 2, height / 2, r, 0, Math.PI * 2); c.stroke();
                if (pct > 0) { c.strokeStyle = col; c.beginPath(); c.arc(width / 2, height / 2, r, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * pct / 100); c.stroke(); }
            }
        }
        DIcon {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: rg.it && rg.it.tag ? -rg.size * 0.07 : 0
            width: rg.size * (rg.it && rg.it.tag ? 0.34 : 0.40); height: width
            kind: rg.it ? rg.it.k : "iphone"
            color: rg.it && rg.it.on ? w.fg : w.fgSub
        }
        Text {
            visible: !!(rg.it && rg.it.tag)
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom; anchors.bottomMargin: rg.size * 0.16
            text: rg.it && rg.it.tag ? rg.it.tag : ""
            color: w.fgSub
            font.family: Fonts.forWeight(Font.Bold, w.fam); font.pixelSize: Math.max(7, 8 * w.s); font.weight: Font.Bold
        }
    }

    // not set up / nothing paired
    Text {
        visible: w.items.length === 0
        anchors.centerIn: parent
        width: parent.width - 2 * w.pad
        horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
        text: !w.tetherOn ? I18n.tr("Turn on iPhone & AirPods in Settings")
             : (!w.live ? I18n.tr("Tether is not running") : I18n.tr("No iPhone or AirPods paired"))
        color: w.fgSub
        font.family: Fonts.forWeight(Font.DemiBold, w.fam); font.pixelSize: 12 * w.s; font.weight: Font.DemiBold
    }

    // ── small: 2 x 2 rings ──
    Grid {
        visible: w.isSmall && w.items.length > 0
        anchors.centerIn: parent
        columns: Math.min(2, w.items.length)
        spacing: 14 * w.s
        Repeater {
            model: w.isSmall ? w.items : []
            delegate: Ring { required property var modelData; it: modelData; size: 54 * w.s }
        }
    }

    // ── medium: one row of rings with the percentage under each ──
    Row {
        visible: w.isMedium && w.items.length > 0
        anchors.centerIn: parent
        spacing: Math.max(10 * w.s, (w.width - 2 * w.pad - w.items.length * 62 * w.s) / Math.max(1, w.items.length))
        Repeater {
            model: w.isMedium ? w.items : []
            delegate: Column {
                required property var modelData
                spacing: 8 * w.s
                Ring { it: modelData; size: 62 * w.s }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: modelData.v >= 0 ? modelData.v + "%" : "–"
                    color: w.fg
                    font.family: Fonts.forWeight(Font.DemiBold, w.fam); font.pixelSize: 15 * w.s; font.weight: Font.DemiBold
                }
            }
        }
    }

    // ── large: list ──
    Column {
        visible: w.isLarge && w.items.length > 0
        x: w.pad + 4 * w.s; y: w.pad + 6 * w.s
        width: w.width - 2 * x
        spacing: 16 * w.s
        Text {
            text: I18n.tr("Batteries")
            color: w.fgSub
            font.family: Fonts.forWeight(Font.DemiBold, w.fam); font.pixelSize: 13 * w.s; font.weight: Font.DemiBold
        }
        Repeater {
            model: w.isLarge ? w.items : []
            delegate: Item {
                required property var modelData
                width: parent.width; height: 40 * w.s
                Ring { anchors.verticalCenter: parent.verticalCenter; it: modelData; size: 40 * w.s }
                Text {
                    x: 52 * w.s; anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - x - 60 * w.s; elide: Text.ElideRight
                    text: modelData.name
                    color: modelData.on ? w.fg : w.fgSub
                    font.family: Fonts.forWeight(Font.DemiBold, w.fam); font.pixelSize: 15 * w.s; font.weight: Font.DemiBold
                }
                Text {
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    text: modelData.v >= 0 ? modelData.v + "%" : (modelData.on ? I18n.tr("Connected") : "–")
                    color: modelData.v >= 0 && modelData.v <= 20 ? w.red : w.fg
                    font.family: Fonts.forWeight(Font.DemiBold, w.fam); font.pixelSize: (modelData.v >= 0 ? 17 : 13) * w.s; font.weight: Font.DemiBold
                }
            }
        }
    }
}
