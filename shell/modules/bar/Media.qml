import QtQuick
import Quickshell.Widgets
import qs.config
import qs.services
import qs.theme
import qs.components

// Now playing. Left click opens the media panel, right / middle click play-pauses.
Chip {
    id: root

    tip: root.player ? [root.player.trackTitle, root.player.trackArtist].filter(s => s).join(" - ") : ""

    readonly property var player: Players.active

    implicitWidth: player ? inner.width + padding * 2 : 0
    padding: Style.gapSm
    active: Ui.isOpen("media", bar.screen?.name)
    onClicked: mouse => {
        if (mouse.button === Qt.LeftButton)
            bar.toggle("media", root);
        else
            player?.togglePlaying();
    }
    // one track per step and event at most: a fast flick shouldn't skip through the album
    onStep: n => {
        if (n > 0)
            player?.previous();
        else
            player?.next();
    }

    Row {
        id: inner

        height: root.height
        spacing: Style.gapSm

        ClippingRectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: 24
            height: 24
            radius: root.player?.isPlaying ? 8 : 12
            color: Colors.soft

            Image {
                id: art

                anchors.fill: parent
                source: root.player?.trackArtUrl ?? ""
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(64, 64)
                asynchronous: true
            }

            Icon {
                anchors.centerIn: parent
                visible: art.status !== Image.Ready
                icon: "music_note"
                size: 15
                color: Colors.softContent
            }

            Behavior on radius {
                Anim {
                    kind: "fast"
                }
            }
        }

        Icon {
            anchors.verticalCenter: parent.verticalCenter
            icon: root.player?.isPlaying ? "graphic_eq" : "pause"
            size: root.bar.iconSize - 2
            color: Colors.primary
            fill: 1
        }

        MText {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(implicitWidth, Config.bar.mediaWidth)
            font.pixelSize: root.bar.textSize
            text: root.player?.trackTitle || root.player?.identity || ""
            font.weight: Font.Medium
        }
    }
}
