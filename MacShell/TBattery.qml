// Battery level for the iPhone & AirPods popover: the percentage, then a small macOS battery outline with the fill inside.
// [MacShell Plus addition, Tether]
import QtQuick

Row {
    id: tb
    property int pct: 0
    property color fg: "white"
    property color track: Qt.rgba(1, 1, 1, 0.2)
    property string fam: "Open Runde"     // already the DemiBold face (inline components can't reach root.fontForWeight)
    spacing: 5
    Text {
        anchors.verticalCenter: parent.verticalCenter
        text: tb.pct + "%"; color: tb.fg
        font.family: tb.fam; font.pixelSize: 12; font.weight: Font.DemiBold
    }
    Item {
        anchors.verticalCenter: parent.verticalCenter
        width: 25; height: 12
        Rectangle {
            width: 22; height: 12; radius: 3.5
            color: "transparent"; border.width: 1; border.color: Qt.rgba(tb.fg.r, tb.fg.g, tb.fg.b, 0.45)
            Rectangle {
                x: 2; y: 2; height: parent.height - 4; radius: 1.8
                width: Math.max(2, (parent.width - 4) * Math.max(0, Math.min(100, tb.pct)) / 100)
                color: tb.pct <= 20 ? "#ff453a" : tb.fg
            }
        }
        Rectangle { x: 23; y: 4; width: 1.6; height: 4; radius: 0.8; color: Qt.rgba(tb.fg.r, tb.fg.g, tb.fg.b, 0.45) }
    }
}
