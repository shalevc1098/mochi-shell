import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.theme

// Your picture from appearance.avatar, with a person icon when there isn't one.
ClippingRectangle {
    id: root

    property real size: 44

    width: size
    height: size
    radius: size / 2
    color: Colors.primaryContainer

    Image {
        id: face

        anchors.fill: parent
        source: Config.appearance.avatar ? `file://${Colors.expand(Config.appearance.avatar)}` : ""
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(root.size * 3, root.size * 3)
        asynchronous: true
        smooth: true
        mipmap: true
    }

    Icon {
        anchors.centerIn: parent
        visible: face.status !== Image.Ready
        icon: "person"
        size: root.size * 0.58
        fill: 1
        color: Colors.primaryContainerContent
    }
}
