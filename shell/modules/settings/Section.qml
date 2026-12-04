import QtQuick
import qs.config
import qs.theme
import qs.components

// A titled group of settings rows, with a reset button for everything inside it.
Column {
    id: root

    property string title
    property string icon
    default property alias rows: body.data
    readonly property var keys: {
        const out = [];
        for (const c of body.children)
            if (c.isSettingRow)
                out.push(...c.keys);
        return out;
    }
    readonly property bool changed: keys.length > 0 && Config.anyChanged(keys)

    spacing: Style.gapSm

    Item {
        width: parent.width
        height: 30

        IconLabel {
            x: Style.gapXs
            anchors.verticalCenter: parent.verticalCenter
            icon: root.icon
            iconSize: 20
            iconFill: 1
            text: root.title
            color: Colors.primary
            font.pixelSize: Style.textMd
            font.weight: Font.DemiBold
        }

        MButton {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: root.changed
            text: "Reset section"
            icon: "undo"
            variant: "text"
            buttonHeight: 28
            onClicked: Config.resetMany(root.keys)
        }
    }

    Rectangle {
        width: parent.width
        height: body.implicitHeight + Style.gapSm * 2
        radius: Style.radiusLg
        color: Colors.card

        Column {
            id: body

            x: Style.gapMd
            y: Style.gapSm
            width: parent.width - Style.gapMd * 2
        }
    }
}
