import QtQuick
import qs.theme

// Quick settings toggle. Pill-shaped when off, morphs into a rounded square when on. `compact`
// shows just the icon; a right click opens the tile's page, the only way in when it's compact.
Rectangle {
    id: root

    property string icon
    property string label
    property string sublabel
    property bool active: false
    property bool hasMenu: false
    property bool compact: false

    readonly property bool hot: Colors.crisp && area.containsMouse && !active
    readonly property color contentColor: active ? Colors.primaryContent : hot ? Colors.hoverContent : Colors.surfaceContent

    signal clicked
    signal menuClicked

    implicitWidth: 180
    implicitHeight: 64
    radius: active ? Style.radiusLg : height / 2
    color: active ? Colors.primary : hot ? Colors.hover : Colors.card
    border.width: active || hot ? 0 : Colors.lineWidth
    border.color: Colors.line
    scale: area.held ? 0.95 : 1

    StateLayer {
        id: area

        color: root.contentColor
        hoverOpacity: Colors.crisp ? 0 : 0.08
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                if (root.hasMenu)
                    root.menuClicked();
            } else {
                root.clicked();
            }
        }
    }

    // the squish is for the tile's shape: its icon and text stay at full size (scaled ones blur)
    Row {
        scale: 1 / root.scale
        x: root.compact ? Math.round((root.width - width) / 2) : Style.gapMd
        width: root.compact ? implicitWidth : (menu.visible ? menu.x : root.width) - Style.gapSm - Style.gapMd
        anchors.verticalCenter: parent.verticalCenter
        spacing: Style.tileGap

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            icon: root.icon
            size: 24
            fill: root.active ? 1 : 0
            color: root.contentColor
        }

        Column {
            visible: !root.compact
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 24 - Style.gapMd

            MText {
                width: parent.width
                text: root.label
                color: root.contentColor
                font.pixelSize: Style.textMd
                font.weight: Font.Medium
            }

            MText {
                width: parent.width
                visible: text !== ""
                text: root.sublabel
                color: root.contentColor
                opacity: 0.78
                font.pixelSize: Style.textXs
            }
        }
    }

    IconButton {
        id: menu

        // undo the tile's squish without touching the button's own
        transform: Scale {
            origin.x: menu.width / 2
            origin.y: menu.height / 2
            xScale: 1 / root.scale
            yScale: 1 / root.scale
        }
        visible: root.hasMenu && !root.compact
        anchors.right: parent.right
        anchors.rightMargin: Style.gapSm
        anchors.verticalCenter: parent.verticalCenter
        size: 32
        icon: "chevron_right"
        contentColor: root.contentColor
        onClicked: root.menuClicked()
    }

    Behavior on radius {
        Anim {
            kind: "fast"
        }
    }
    Behavior on scale {
        Anim {
            kind: "press"
        }
    }
    Behavior on color {
        CAnim {}
    }
}
