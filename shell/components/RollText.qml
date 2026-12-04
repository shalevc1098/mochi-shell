import QtQuick
import qs.theme

// Text that rolls when it changes: the old text slides up and fades out while the new one slides
// in from below. For things that change now and then (clock digits, dates, temperatures).
Item {
    id: root

    property string text
    property alias font: front.font
    property alias color: front.color
    property alias horizontalAlignment: front.horizontalAlignment
    property alias lineHeight: front.lineHeight
    property alias wrapMode: front.wrapMode
    property alias textFormat: front.textFormat
    property real progress: 1 // 0 -> 1 while rolling

    implicitWidth: Math.max(front.implicitWidth, progress < 1 ? back.implicitWidth : 0)
    implicitHeight: front.implicitHeight
    clip: progress < 1

    onTextChanged: {
        back.text = front.text;
        front.text = root.text;
        if (back.text !== "") {
            progress = 0;
            roll.restart();
        }
    }

    Component.onCompleted: front.text = root.text

    Anim {
        id: roll

        target: root
        property: "progress"
        to: 1
        kind: "spatial"
    }

    MText {
        id: back

        y: -root.height * 0.6 * root.progress
        opacity: 1 - root.progress
        visible: root.progress < 1
        width: root.width
        font: front.font
        color: front.color
        horizontalAlignment: front.horizontalAlignment
        lineHeight: front.lineHeight
        wrapMode: front.wrapMode
        textFormat: front.textFormat
    }

    MText {
        id: front

        y: root.height * 0.6 * (1 - root.progress)
        opacity: root.progress
        width: root.width
    }
}
