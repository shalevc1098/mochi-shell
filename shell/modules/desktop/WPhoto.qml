import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.theme
import qs.components

// Picture frame: a random photo from a folder, cross-fading to the next every few minutes.
// Click for the next one. Shapes: rounded | circle | arch | pill | clover
Item {
    id: root

    required property var widget
    readonly property Look look: Look {
        widget: root.widget
    }
    readonly property string dir: Colors.expand(widget.dir || "~/Pictures")
    readonly property string shape: widget.shape ?? "rounded"
    readonly property real size: 300
    property var files: []
    property int index: -1
    property bool flip: false // true: image a is the current one

    function next(): void {
        if (files.length === 0)
            return;
        let i = Math.floor(Math.random() * files.length);
        if (files.length > 1 && i === index)
            i = (i + 1) % files.length;
        index = i;
        // load into the hidden image; it becomes the current one (cross-fading) once it's ready.
        // Flipping right away faded the old photo out over an empty frame while the new one decoded.
        const url = `file://${files[i]}`;
        const hidden = flip ? b : a;
        waiting = true;
        hidden.source = url;
        // the hidden image may already hold this photo (from two turns ago): then there's no
        // status change to wait for, and it would have waited forever
        loaded(hidden, hidden === a);
    }

    property bool waiting: false

    function loaded(img: var, isA: bool): void {
        // the hidden one finished: show it
        if (!waiting || isA === flip)
            return;
        if (img.status === Image.Ready || img.status === Image.Error) {
            waiting = false;
            if (img.status === Image.Ready)
                flip = !flip;
        }
    }

    implicitWidth: shape === "pill" ? size * 0.8 : size
    implicitHeight: shape === "arch" ? size * 1.25 : shape === "pill" ? size * 1.3 : size

    onDirChanged: list.running = true

    Process {
        id: list

        running: true
        command: ["sh", "-c", `find -L '${root.dir.replace(/'/g, "'\\''")}' -maxdepth 2 -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) 2>/dev/null | head -2000`]
        stdout: StdioCollector {
            onStreamFinished: {
                root.files = text.split("\n").filter(l => l);
                root.next();
            }
        }
    }

    Timer {
        interval: Math.max(1, Number(root.widget.minutes) || 10) * 60000
        running: root.files.length > 1
        repeat: true
        onTriggered: root.next()
    }

    // clover: the photo is cut out by the shape (rendered into a layer only when the photo changes)
    MShape {
        id: cloverMask

        visible: false
        anchors.fill: parent
        shape: "clover"
        color: "white"
        layer.enabled: root.shape === "clover"
    }

    ClippingRectangle {
        anchors.fill: parent
        radius: root.shape === "circle" || root.shape === "pill" ? width / 2 : root.shape === "arch" || root.shape === "clover" ? 0 : Style.radiusXl * 1.4
        topLeftRadius: root.shape === "arch" ? width / 2 : radius
        topRightRadius: root.shape === "arch" ? width / 2 : radius
        bottomLeftRadius: root.shape === "arch" ? Style.radiusXl : radius
        bottomRightRadius: root.shape === "arch" ? Style.radiusXl : radius
        color: root.shape === "clover" ? root.look.card : Colors.alpha(Colors.panel, 0.6)
        layer.enabled: root.shape === "clover"
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: cloverMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }

        Icon {
            anchors.centerIn: parent
            visible: root.files.length === 0
            icon: "image_not_supported"
            size: 48
            color: Colors.surfaceVariantContent
        }

        Image {
            id: a

            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(root.size * 2, root.size * 2.5)
            asynchronous: true
            opacity: root.flip && status === Image.Ready ? 1 : 0
            onStatusChanged: root.loaded(a, true)

            Behavior on opacity {
                Anim {
                    kind: "effect"
                }
            }
        }

        Image {
            id: b

            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(root.size * 2, root.size * 2.5)
            asynchronous: true
            opacity: !root.flip && status === Image.Ready ? 1 : 0
            onStatusChanged: root.loaded(b, false)

            Behavior on opacity {
                Anim {
                    kind: "effect"
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.next()
    }
}
