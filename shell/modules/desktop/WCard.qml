import QtQuick
import qs.theme

// Card behind the desktop widgets that need one: solid and tinted like Pixel's widgets.
Rectangle {
    id: root

    property real pad: Style.gapXl
    default property alias content: body.data

    implicitWidth: body.implicitWidth + pad * 2
    implicitHeight: body.implicitHeight + pad * 2
    radius: Style.radiusXl
    color: Colors.widget

    Column {
        id: body

        x: root.pad
        y: root.pad
        spacing: Style.gapMd
    }
}
