import QtQuick
import qs.config
import Quickshell.Widgets
import qs.services
import qs.theme
import qs.components

// Now playing, like Android's media player: the album art fills the card behind a dark
// gradient, the app's icon in the corner, title and artist, a big play button (a circle while
// paused, a rounded square while playing) and the squiggly seek bar between previous and next.
// Hidden when nothing plays, except while arranging (then an empty version of the same card).
Item {
    id: root

    required property var widget
    readonly property Look look: Look {
        widget: root.widget
    }
    property bool editing: false
    readonly property var player: Players.active
    // read by the frame (not `visible`: a hidden frame would make this look hidden forever)
    readonly property bool shown: player !== null || editing
    readonly property bool playing: player?.isPlaying ?? false
    readonly property bool hasArt: cover.status === Image.Ready
    // the play button takes the cover's colors, unless this widget has an accent of its own
    readonly property bool tinted: !root.widget?.accent
    readonly property color ink: hasArt ? "white" : Colors.surfaceContent
    readonly property color inkSoft: hasArt ? Qt.rgba(1, 1, 1, 0.75) : Colors.surfaceVariantContent
    readonly property real length: player?.length ?? 0

    implicitWidth: Config.desktop.mediaWidth
    implicitHeight: 190

    // the position only updates when asked
    Timer {
        interval: 1000
        repeat: true
        running: root.playing && root.visible
        onTriggered: root.player?.positionChanged()
    }

    ClippingRectangle {
        anchors.fill: parent
        radius: Style.radiusXl
        color: root.look.card

        Image {
            id: cover

            anchors.fill: parent
            source: root.player?.trackArtUrl ?? ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize: Qt.size(512, 512)
            opacity: status === Image.Ready ? 1 : 0

            Behavior on opacity {
                Anim {
                    kind: "effect"
                }
            }
        }

        CoverColors {
            id: tint

            image: cover
            active: root.tinted && Config.media.coverColors
        }

        // keeps the text and controls readable on any cover
        Rectangle {
            anchors.fill: parent
            visible: root.hasArt
            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop {
                    position: 0
                    color: Qt.rgba(0, 0, 0, 0.72)
                }
                GradientStop {
                    position: 1
                    color: Qt.rgba(0, 0, 0, 0.38)
                }
            }
        }
    }

    // app icon
    AppIcon {
        id: appIcon

        x: Style.gapLg
        y: Style.gapLg
        implicitSize: 22
        name: Apps.iconFor(root.player?.desktopEntry || (root.player?.identity ?? "").toLowerCase())
        visible: root.player !== null && status === Image.Ready
    }
    Icon {
        x: Style.gapLg
        y: Style.gapLg
        visible: !appIcon.visible
        icon: root.player ? "music_note" : "music_off"
        size: 22
        color: root.inkSoft
    }

    // title and artist, with the play button beside them
    Item {
        x: Style.gapLg
        y: 52
        width: parent.width - Style.gapLg * 2
        height: 64

        Column {
            anchors.left: parent.left
            anchors.right: play.left
            anchors.rightMargin: Style.gapMd
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            MText {
                width: parent.width
                text: root.player?.trackTitle || (root.player ? root.player.identity : "Nothing playing")
                color: root.ink
                font.pixelSize: Style.textXl
                font.weight: Font.DemiBold
            }
            MText {
                width: parent.width
                visible: text !== ""
                text: root.player ? (root.player.trackArtist || "") : "Play something and it shows up here"
                color: root.inkSoft
                font.pixelSize: Style.textMd
            }
        }

        Rectangle {
            id: play

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 56
            height: 56
            radius: root.playing ? 18 : 28
            color: tint.use ? tint.accentContainer : root.look.accentContainer
            opacity: root.player ? 1 : 0.5
            scale: playArea.pressed ? 0.9 : 1

            Behavior on radius {
                Anim {
                    kind: "spatial"
                }
            }
            Behavior on scale {
                Anim {
                    kind: "press"
                }
            }

            Icon {
                scale: 1 / play.scale // the squish is for the button; the icon stays sharp
                anchors.centerIn: parent
                icon: root.playing ? "pause" : "play_arrow"
                size: 30
                fill: 1
                color: tint.use ? tint.accentContainerContent : root.look.accentContainerContent
            }

            MouseArea {
                id: playArea

                anchors.fill: parent
                enabled: root.player !== null
                cursorShape: Qt.PointingHandCursor
                onClicked: root.player?.togglePlaying()
            }
        }
    }

    // previous, seek bar, next
    Item {
        x: Style.gapSm
        y: parent.height - height - Style.gapSm
        width: parent.width - Style.gapSm * 2
        height: 44

        IconButton {
            id: prev

            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            size: 40
            icon: "skip_previous"
            contentColor: root.ink
            enabled: root.player?.canGoPrevious ?? false
            opacity: enabled ? 1 : 0.4
            onClicked: root.player?.previous()
        }

        Squiggle {
            anchors.left: prev.right
            anchors.leftMargin: Style.gapSm
            anchors.right: next.left
            anchors.rightMargin: Style.gapSm
            anchors.verticalCenter: parent.verticalCenter
            value: root.length > 0 ? (root.player?.position ?? 0) / root.length : 0
            playing: root.playing
            seekable: (root.player?.canSeek ?? false) && root.length > 0
            color: tint.use ? tint.accent : root.hasArt ? "white" : root.look.accent
            trackColor: tint.use ? Colors.alpha(tint.accent, 0.35) : root.hasArt ? Qt.rgba(1, 1, 1, 0.35) : Colors.track
            onSeek: v => {
                if (root.player)
                    root.player.position = v * root.length;
            }
        }

        IconButton {
            id: next

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            size: 40
            icon: "skip_next"
            contentColor: root.ink
            enabled: root.player?.canGoNext ?? false
            opacity: enabled ? 1 : 0.4
            onClicked: root.player?.next()
        }
    }
}
