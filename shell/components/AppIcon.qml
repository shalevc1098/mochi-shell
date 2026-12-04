import QtQuick
import Quickshell
import qs.services

// Icon from a theme name, absolute path or URL, with a generic fallback.
// The image is decoded once at a fixed size (from implicitSize, not the live size), so it hits
// Qt's image cache every time instead of reloading whenever its size changes.
Item {
    id: root

    property string name
    property string fallback: "application-x-executable"
    property real implicitSize: 24
    property alias status: image.status
    property alias mipmap: image.mipmap
    // load right away (best when the icon is already cached, e.g. by the launcher's preload)
    property bool instant: false
    readonly property int decodeSize: Math.ceil(implicitSize * 2)

    function resolve(n: string): string {
        // some tray apps send "image://icon/name?path=/dir/with/icons"
        if (n && n.includes("?path=")) {
            const [icon, dir] = n.split("?path=");
            return `file://${dir}/${icon.slice(icon.lastIndexOf("/") + 1)}`;
        }
        // a theme icon by URL (tray items and menus send these): ours when we can find it; else
        // Quickshell's lookup, which knows a few more places, but draws a magenta checkerboard for
        // an icon nobody has, so with no fallback (tray menus) an unknown one stays empty
        if (n && n.startsWith("image://icon/")) {
            const name = n.slice(13);
            if (Icons.has(name))
                return Icons.url(name, "");
            return fallback ? n : "";
        }
        if (n && n.includes("://"))
            return n;
        return Icons.url(n, fallback);
    }

    implicitWidth: implicitSize
    implicitHeight: implicitSize

    Image {
        id: image

        anchors.fill: parent
        source: root.resolve(root.name)
        sourceSize: Qt.size(root.decodeSize, root.decodeSize)
        fillMode: Image.PreserveAspectFit
        asynchronous: !root.instant
        smooth: true
        mipmap: true
    }
}
