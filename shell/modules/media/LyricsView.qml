pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// The song's lyrics under the media player: synced ones follow the music with the line being
// sung in the middle (click a line to jump there); unsynced ones are just text to scroll.
Item {
    id: root

    // shown on screen right now: lyrics are looked up only then
    property bool showing: false
    onShowingChanged: Lyrics.watchers += showing ? 1 : -1
    Component.onDestruction: if (showing)
        Lyrics.watchers--

    readonly property real rowHeight: Style.textLg * 2
    readonly property bool found: Lyrics.status === "synced" || Lyrics.status === "plain"
    // tall enough for the message alone: no lyrics leave no big empty box
    readonly property real noteHeight: note.implicitHeight + Style.gapLg * 2
    property color accent: Colors.primary // the line being sung (the cover's color in the panel)

    MText {
        id: note

        anchors.centerIn: parent
        width: parent.width - Style.gapLg * 2
        visible: !root.found
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: Lyrics.status === "loading" ? "Looking for lyrics..." : Lyrics.status === "error" ? "Couldn't reach lrclib.net" : "No lyrics found for this song"
        color: Colors.surfaceVariantContent
    }

    ListView {
        id: list

        anchors.fill: parent
        visible: Lyrics.status === "synced"
        clip: true
        model: Lyrics.status === "synced" ? Lyrics.lines : []
        currentIndex: Lyrics.current
        // the line being sung stays in the middle; before the first one the list rests at the top
        highlightRangeMode: ListView.ApplyRange
        preferredHighlightBegin: height / 2 - root.rowHeight / 2
        preferredHighlightEnd: height / 2 + root.rowHeight / 2
        highlightMoveDuration: Motion.normal
        boundsBehavior: Flickable.StopAtBounds

        delegate: Item {
            id: row

            required property var modelData
            required property int index
            readonly property bool now: index === Lyrics.current
            // lines fade out toward the list's edges instead of being cut off in a hard line
            readonly property real edge: Math.min(y - list.contentY, list.contentY + list.height - y - height)
            readonly property real fade: Math.max(0, Math.min(1, (edge + height / 2) / (list.height * 0.2)))

            width: list.width
            height: Math.max(root.rowHeight, label.implicitHeight + Style.gapSm)
            opacity: fade

            MText {
                id: label

                anchors.centerIn: parent
                width: parent.width - Style.gapLg * 2
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                text: row.modelData.text || "♪"
                font.pixelSize: Style.textLg
                font.weight: row.now ? Font.Bold : Font.Medium
                color: row.now ? root.accent : Colors.surfaceVariantContent
                opacity: row.now ? 1 : row.index < Lyrics.current ? 0.45 : 0.75
                scale: row.now ? 1.06 : 1

                Behavior on scale {
                    Anim {
                        kind: "fast"
                    }
                }
                Behavior on opacity {
                    Anim {
                        kind: "effect"
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Lyrics.player?.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: Lyrics.seek(row.modelData.t)
            }
        }

        WheelScroll {
            flickable: list
        }
    }

    Flickable {
        id: plainScroll

        anchors.fill: parent
        visible: Lyrics.status === "plain"
        clip: true
        contentHeight: plainText.height + Style.gapLg * 2
        boundsBehavior: Flickable.StopAtBounds

        WheelScroll {
            flickable: plainScroll
        }

        MText {
            id: plainText

            x: Style.gapLg
            y: Style.gapLg
            width: parent.width - Style.gapLg * 2
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: `${Lyrics.plain}\n\n(not timed to the music)`
            color: Colors.surfaceVariantContent
            lineHeight: 1.3
        }
    }
}
