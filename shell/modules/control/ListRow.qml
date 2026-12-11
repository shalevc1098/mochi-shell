import QtQuick
import qs.theme
import qs.components

// A row in a detail page: icon, two lines of text, optional trailing icon (with a short value
// after it: a device's battery).
Rectangle {
    id: root

    property string icon
    property string title
    property string subtitle
    property string trailing: ""
    property string trailingText: ""
    property bool selected: false
    property bool busy: false

    signal clicked

    width: parent?.width ?? 300
    implicitHeight: 52
    radius: Style.radiusMd
    color: selected ? Colors.selected : Colors.alpha(Colors.selected, 0)
    scale: area.held ? 0.97 : 1

    Behavior on scale {
        Anim {
            kind: "press"
        }
    }
    Behavior on color {
        CAnim {}
    }

    StateLayer {
        id: area

        onClicked: root.clicked()
    }

    // the squish is for the row's shape: its icons and text stay at full size (scaled ones blur)
    Icon {
        id: lead

        scale: 1 / root.scale
        x: Style.gapMd
        anchors.verticalCenter: parent.verticalCenter
        icon: root.icon
        size: 22
        fill: root.selected ? 1 : 0
        color: root.selected ? Colors.selectedContent : Colors.surfaceVariantContent
        opacity: root.busy ? 0.4 : 1
    }

    Column {
        scale: 1 / root.scale
        anchors.left: lead.right
        anchors.leftMargin: Style.gapMd
        anchors.right: (value.visible ? value : tail).left
        anchors.rightMargin: Style.gapSm
        anchors.verticalCenter: parent.verticalCenter

        MText {
            width: parent.width
            text: root.title
            font.weight: Font.Medium
            color: root.selected ? Colors.selectedContent : Colors.surfaceContent
        }

        MText {
            width: parent.width
            visible: text !== ""
            text: root.subtitle
            font.pixelSize: Style.textXs
            color: root.selected ? Colors.selectedContent : Colors.surfaceVariantContent
        }
    }

    Icon {
        id: tail

        scale: 1 / root.scale
        anchors.right: parent.right
        anchors.rightMargin: Style.gapMd
        anchors.verticalCenter: parent.verticalCenter
        icon: root.trailing
        visible: root.trailing !== "" && !value.visible
        size: 18
        color: root.selected ? Colors.selectedContent : Colors.surfaceVariantContent
    }

    IconLabel {
        id: value

        scale: 1 / root.scale
        anchors.right: parent.right
        anchors.rightMargin: Style.gapMd
        anchors.verticalCenter: parent.verticalCenter
        visible: root.trailingText !== ""
        icon: root.trailing
        iconSize: 18
        text: root.trailingText
        font.pixelSize: Style.textSm
        font.features: ({
                "tnum": 1
            })
        color: root.selected ? Colors.selectedContent : Colors.surfaceVariantContent
    }
}
