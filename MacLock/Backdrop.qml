// Local patch (face-unlock bubble): MacLock's wallpaper, drawn on an Overlay layer-shell surface under the
// (transparent) session-lock surface, the way end4-pC does it. With Hyprland's session_lock_xray the
// face-unlock agent's bubble (also an Overlay layer surface, mapped later) then shows above the wallpaper.
// Mirrors the wallpaper part of LockScreen.qml's scene (wallpaper / video, engaged blur, vignette).
import QtQuick
import QtQuick.Effects
import QtMultimedia

Item {
    id: bd
    required property var st
    property bool shown: false
    readonly property bool leaving: st.unlocking

    Timer { interval: 450; running: true; onTriggered: bd.shown = true }
    Connections {
        target: wall
        function onStatusChanged() { if (wall.status === Image.Ready || wall.status === Image.Error) bd.shown = true; }
    }

    opacity: shown && !leaving ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: bd.leaving ? 420 : 650; easing.type: Easing.OutQuint } }

    Rectangle { anchors.fill: parent; color: "#0b0b10" }
    Image {
        id: wall
        anchors.fill: parent
        source: bd.st.wallpaper !== "" ? "file://" + bd.st.wallpaper : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true; cache: true; smooth: true
        sourceSize.width: Math.max(1, Math.min(bd.width * 1.15, 2560))
        scale: bd.leaving ? 1.06 : (bd.shown ? 1.0 : 1.09)
        Behavior on scale { NumberAnimation { duration: bd.leaving ? 520 : 650; easing.type: Easing.OutQuint } }
    }
    Loader {
        id: wallVideo
        anchors.fill: wall
        scale: wall.scale
        active: bd.st.wallpaperVideo !== ""
        sourceComponent: Item {
            MediaPlayer {
                source: "file://" + bd.st.wallpaperVideo
                loops: MediaPlayer.Infinite
                videoOutput: vo
                Component.onCompleted: play()
            }
            VideoOutput { id: vo; anchors.fill: parent; fillMode: VideoOutput.PreserveAspectCrop }
        }
    }
    MultiEffect {
        source: wallVideo.active ? wallVideo : wall
        anchors.fill: wall
        scale: wall.scale
        blurEnabled: true; blurMax: 48
        blur: bd.st.engaged ? 0.55 : 0.0
        opacity: bd.st.engaged ? 1 : 0
        visible: opacity > 0.002
        Behavior on blur { NumberAnimation { duration: 650; easing.type: Easing.OutQuint } }
        Behavior on opacity { NumberAnimation { duration: 650; easing.type: Easing.OutQuint } }
    }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.22) }
            GradientStop { position: 0.35; color: Qt.rgba(0, 0, 0, 0.0) }
            GradientStop { position: 0.72; color: Qt.rgba(0, 0, 0, 0.0) }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.30) }
        }
    }
}
