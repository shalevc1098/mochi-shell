import QtQuick
import qs.theme
import qs.components

// Shared look for control center detail pages: a title row (with optional switch) and a list.
Rectangle {
    id: root

    property string title
    property bool showSwitch: false
    property bool checked: false
    property string actionIcon: ""
    property bool actionActive: false
    default property alias content: list.data

    signal toggled
    signal action

    implicitHeight: header.height + list.implicitHeight + Style.gapMd * 2 + Style.gapSm
    radius: Style.radiusLg
    color: Colors.card

    Item {
        id: header

        x: Style.gapMd
        y: Style.gapMd
        width: parent.width - Style.gapMd * 2
        height: 32

        MText {
            anchors.verticalCenter: parent.verticalCenter
            text: root.title
            font.pixelSize: Style.textLg
            font.weight: Font.DemiBold
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.gapSm

            IconButton {
                visible: root.actionIcon !== ""
                anchors.verticalCenter: parent.verticalCenter
                size: 32
                icon: root.actionIcon
                toggled: root.actionActive
                onClicked: root.action()
            }

            MSwitch {
                visible: root.showSwitch
                anchors.verticalCenter: parent.verticalCenter
                checked: root.checked
                onToggled: root.toggled()
            }
        }
    }

    Column {
        id: list

        x: Style.gapSm
        anchors.top: header.bottom
        anchors.topMargin: Style.gapSm
        width: parent.width - Style.gapSm * 2
        spacing: 2
    }
}
