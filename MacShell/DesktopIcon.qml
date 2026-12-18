// DesktopIcon — one file / folder / app on the desktop. Purely visual: all mouse handling lives in Desktop.qml.
//
// Selected look: a frosted, translucent grey rounded square behind the icon with a light rim (no accent colour).
import QtQuick

Item {
    id: ic

    property var item: null              // { name, path, isDir, isApp, kind }
    property string source: ""           // resolved icon image
    property string fam: "Open Runde"
    property int iconSize: 48
    property bool selected: false
    property bool dropTarget: false      // another icon is being dragged over this one
    property bool dragging: false
    property string emoji: ""            // emoji shown on a folder ("" = none)
    property bool editing: false         // inline rename: the name turns into a text field
    property bool dark: true
    signal renameDone(string newName)    // Enter / click elsewhere
    signal renameCancelled()             // Esc

    readonly property string shownName: item ? (item.isApp ? item.name.replace(/\.desktop$/i, "") : item.name) : ""
    property bool finishing: false
    function finishRename(ok) {
        if (finishing || !editing) return;
        finishing = true;
        if (ok) renameDone(nameEdit.text.replace(/[\r\n\/]/g, "").trim()); else renameCancelled();
        finishing = false;
    }
    onEditingChanged: if (editing) {
        nameEdit.text = shownName;
        // like Finder / Explorer: the name is selected, the extension is not
        var dot = (item && !item.isDir && !item.isApp) ? shownName.lastIndexOf(".") : -1;
        Qt.callLater(function () { nameEdit.forceActiveFocus(); nameEdit.select(0, dot > 0 ? dot : shownName.length); });
    }

    readonly property int pad: 10
    readonly property int boxSize: iconSize + 2 * pad
    // pictures (screenshots) are shown as a short landscape thumbnail instead of a square one
    readonly property bool isPicture: item !== null && item.kind === "Image"
    readonly property int iconH: isPicture ? Math.round(iconSize * 0.6) : iconSize
    readonly property int boxH: iconH + 2 * pad

    property bool cut: false             // Ctrl+X'd, waiting for a paste: drawn faded, like in a file manager
    opacity: dragging ? 0.82 : (cut ? 0.45 : 1.0)

    // ── selection / drop highlight ──
    Item {
        id: box
        anchors.horizontalCenter: parent.horizontalCenter
        y: 0
        width: ic.boxSize; height: ic.boxH
        opacity: (ic.selected || ic.dropTarget) ? 1 : 0

        // soft dark hairline just outside the rim, so the highlight stays readable on bright wallpapers
        Rectangle {
            anchors.fill: parent; anchors.margins: -1
            radius: 19
            color: "transparent"
            border.width: 1
            border.color: Qt.rgba(0, 0, 0, 0.16)
        }
        // frosted grey body
        Rectangle {
            anchors.fill: parent
            radius: 18
            color: ic.selected ? Qt.rgba(0.80, 0.82, 0.82, 0.32) : Qt.rgba(0.80, 0.82, 0.82, 0.22)
            border.width: 1.5
            border.color: Qt.rgba(1, 1, 1, ic.selected ? 0.42 : 0.30)
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.07) }
                GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.00) }
            }
        }
    }

    // ── the icon itself: app icon, folder, image thumbnail or a plain document ──
    Image {
        id: img
        anchors.horizontalCenter: parent.horizontalCenter
        y: ic.pad
        width: ic.iconSize; height: ic.iconH
        asynchronous: !String(source).startsWith("image://icon/"); cache: true; smooth: true; mipmap: true
        fillMode: ic.item && ic.item.kind === "Image" ? Image.PreserveAspectCrop : Image.PreserveAspectFit
        sourceSize: Qt.size(ic.iconSize * 2, ic.iconSize * 2)
        source: ic.source
    }

    // ── emoji set on a folder: drawn on the folder's body ──
    Text {
        visible: ic.emoji !== ""
        anchors.horizontalCenter: img.horizontalCenter
        y: ic.pad + Math.round(ic.iconH * 0.34)
        text: ic.emoji
        font.pixelSize: Math.round(ic.iconSize * 0.42)
        renderType: Text.QtRendering
    }

    // ── name ──
    Text {
        visible: !ic.editing
        anchors.horizontalCenter: parent.horizontalCenter
        y: ic.boxH + 3
        width: parent.width - 8
        horizontalAlignment: Text.AlignHCenter
        maximumLineCount: 2; wrapMode: Text.Wrap; elide: Text.ElideMiddle
        text: ic.item ? (ic.item.isApp ? ic.item.name.replace(/\.desktop$/i, "") : ic.item.name) : ""
        color: "white"; font.family: ic.fam; font.pixelSize: 11
        style: Text.Outline; styleColor: Qt.rgba(0, 0, 0, 0.55)
    }

    // ── inline rename field ──
    Rectangle {
        visible: ic.editing
        anchors.horizontalCenter: parent.horizontalCenter
        y: ic.boxH + 1
        width: Math.min(ic.width + 24, Math.max(nameEdit.contentWidth, 20) + 10)
        height: nameEdit.contentHeight + 4
        radius: 4
        color: ic.dark ? "#2b2b30" : "white"
        border.width: 1
        border.color: Qt.rgba(0.04, 0.52, 1, 0.9)
        TextEdit {
            id: nameEdit
            anchors.centerIn: parent
            width: ic.width + 24 - 10
            horizontalAlignment: TextEdit.AlignHCenter
            wrapMode: TextEdit.WrapAnywhere
            color: ic.dark ? "white" : "black"
            selectionColor: Qt.rgba(0.04, 0.52, 1, 0.55)
            selectedTextColor: ic.dark ? "white" : "black"
            selectByMouse: true
            font.family: ic.fam; font.pixelSize: 11
            Keys.onReturnPressed: ic.finishRename(true)
            Keys.onEnterPressed: ic.finishRename(true)
            Keys.onEscapePressed: ic.finishRename(false)
            Keys.onTabPressed: ic.finishRename(true)
            onActiveFocusChanged: if (!activeFocus && ic.editing) ic.finishRename(true)
        }
    }
}
