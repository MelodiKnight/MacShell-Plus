// BananaDrop: a small pill button for its popover (MacBar.qml)   [local addition]
import QtQuick

Rectangle {
    id: pill
    property string label: ""
    property bool primary: false
    property bool selected: false
    property color accent: "#0A84FF"
    property color fg: "white"
    property color hover: Qt.rgba(1, 1, 1, 0.14)
    property string fam: ""
    signal clicked()
    width: pillTxt.implicitWidth + 24; height: 26; radius: height / 2
    color: primary ? (pillMa.containsMouse ? Qt.lighter(accent, 1.12) : accent)
         : (selected ? accent : (pillMa.containsMouse ? hover : Qt.rgba(0.5, 0.5, 0.5, 0.18)))
    Text {
        id: pillTxt
        anchors.centerIn: parent
        text: pill.label
        color: pill.primary || pill.selected ? "white" : pill.fg
        font.family: pill.fam; font.pixelSize: 12; font.weight: Font.DemiBold
    }
    MouseArea { id: pillMa; anchors.fill: parent; hoverEnabled: true; onClicked: pill.clicked() }
}
