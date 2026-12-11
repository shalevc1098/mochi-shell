import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs.config
import qs.services
import qs.theme

// Now-playing card with art, seekable progress and controls. The play button morphs between a
// circle (paused) and a rounded square (playing).
Rectangle {
    id: root

    property var player: Players.active
    property real artSize: 112
    property bool extras: false // the media panel's own buttons: lyrics, what's this song
    property bool coverColors: false // the buttons and seek bar take the cover's colors
    property bool animateColors: true // CoverColors.animate
    readonly property CoverColors tones: tint // read by the panel (lyrics, waiting for the cover)
    // what the text, seek bar and buttons need at least; a small art size doesn't squeeze them
    readonly property real contentMin: title.implicitHeight + artist.implicitHeight + (seek.visible ? seek.height + breath.height + info.spacing : 0) + controls.height + info.spacing * 3
    readonly property real innerHeight: Math.max(artSize, contentMin)

    implicitWidth: 380
    implicitHeight: innerHeight + Style.gapMd * 2
    radius: Style.radiusLg
    color: Colors.card

    Timer {
        interval: 1000
        repeat: true
        running: root.visible && (root.player?.isPlaying ?? false)
        onTriggered: root.player?.positionChanged()
    }

    ClippingRectangle {
        id: art

        x: Style.gapMd
        y: Style.gapMd + (root.innerHeight - root.artSize) / 2
        width: root.artSize
        height: root.artSize
        radius: root.player?.isPlaying ? Style.radiusLg : Style.radiusMd
        color: Colors.soft

        Image {
            id: cover

            anchors.fill: parent
            source: root.player?.trackArtUrl ?? ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize: Qt.size(256, 256)
        }

        CoverColors {
            id: tint

            image: cover
            active: root.coverColors && Config.media.coverColors
            animate: root.animateColors
        }

        Icon {
            anchors.centerIn: parent
            visible: cover.status !== Image.Ready
            icon: "music_note"
            size: 40
            color: Colors.softContent
        }

        Behavior on radius {
            Anim {
                kind: "fast"
            }
        }
    }

    Column {
        id: info

        anchors.left: art.right
        anchors.leftMargin: Style.gapMd
        anchors.right: parent.right
        anchors.rightMargin: Style.gapMd
        // centered beside the art as one group: stretched to the art's height, the title and
        // artist sat far above the seek bar
        y: Style.gapMd + Math.max(0, (root.innerHeight - implicitHeight) / 2)
        spacing: 2

        MText {
            id: title

            width: parent.width - (corner.width > 0 ? corner.width + Style.gapSm : 0)
            text: root.player?.trackTitle || "Nothing playing"
            font.pixelSize: Style.textLg
            font.weight: Font.DemiBold
        }

        MText {
            id: artist

            width: title.width
            text: root.player?.trackArtist || root.player?.identity || ""
            color: Colors.surfaceVariantContent
            font.pixelSize: Style.textSm
        }

        Item {
            width: parent.width
            height: Math.min(Style.gapSm, Math.max(0, root.innerHeight - root.contentMin))
        }

        // Android's wavy seek bar: travels while playing, a straight line while paused
        Squiggle {
            id: seek

            readonly property real length: root.player?.length ?? 0

            width: parent.width
            height: 20
            visible: (root.player?.lengthSupported ?? false) && length > 0
            value: length > 0 ? (root.player?.position ?? 0) / length : 0
            playing: root.player?.isPlaying ?? false
            seekable: root.player?.canSeek ?? false
            color: tint.accent
            trackColor: Colors.alpha(tint.accent, 0.28)
            onSeek: v => {
                if (root.player)
                    root.player.position = v * length;
            }
        }

        // the big play button reached up to the seek bar's handle with only the column's 2 px
        Item {
            id: breath

            visible: seek.visible
            width: 1
            height: Style.gapXs
        }

        // the play button takes the row's leftover width (like Android's player): at its own
        // size it left an empty stretch at the end of the row
        RowLayout {
            id: controls

            width: parent.width
            spacing: Style.gapSm

            // shuffle and repeat at the ends, like Android's player: soft squares, filled while on
            IconButton {
                accent: tint.accentContainer
                accentContent: tint.accentContainerContent
                solidHover: false
                visible: root.player?.shuffleSupported ?? false
                icon: "shuffle"
                size: 40
                toggled: root.player?.shuffle ?? false
                baseColor: toggled ? tint.accentContainer : tint.accentSoft
                contentColor: toggled ? tint.accentContainerContent : tint.accentSoftContent
                radius: Style.radiusMd
                onClicked: root.player.shuffle = !root.player.shuffle
            }

            IconButton {
                accent: tint.accentContainer
                accentContent: tint.accentContainerContent
                solidHover: false
                icon: "skip_previous"
                size: 40
                // a soft rounded square in the cover's hue, like Android's player
                baseColor: tint.accentSoft
                contentColor: tint.accentSoftContent
                radius: Style.radiusMd
                enabled: root.player?.canGoPrevious ?? false
                onClicked: root.player?.previous()
            }

            IconButton {
                accent: tint.accentContainer
                accentContent: tint.accentContainerContent
                solidHover: false
                Layout.fillWidth: true
                icon: root.player?.isPlaying ? "pause" : "play_arrow"
                variant: "filled"
                // nothing to play: greyed like next / previous instead of a bright button that does nothing
                enabled: (root.player?.canTogglePlaying ?? false) || (root.player?.canPlay ?? false)
                size: 44
                iconSize: 26
                radius: root.player?.isPlaying ? Style.radiusMd : height / 2
                onClicked: root.player?.togglePlaying()
            }

            IconButton {
                accent: tint.accentContainer
                accentContent: tint.accentContainerContent
                solidHover: false
                icon: "skip_next"
                size: 40
                // a soft rounded square in the cover's hue, like Android's player
                baseColor: tint.accentSoft
                contentColor: tint.accentSoftContent
                radius: Style.radiusMd
                enabled: root.player?.canGoNext ?? false
                onClicked: root.player?.next()
            }

            // off, the whole list, this song (the order Android and Spotify go through)
            IconButton {
                accent: tint.accentContainer
                accentContent: tint.accentContainerContent
                solidHover: false
                readonly property int loop: root.player?.loopState ?? MprisLoopState.None

                visible: root.player?.loopSupported ?? false
                icon: loop === MprisLoopState.Track ? "repeat_one" : "repeat"
                size: 40
                toggled: loop !== MprisLoopState.None
                baseColor: toggled ? tint.accentContainer : tint.accentSoft
                contentColor: toggled ? tint.accentContainerContent : tint.accentSoftContent
                radius: Style.radiusMd
                onClicked: root.player.loopState = loop === MprisLoopState.None ? MprisLoopState.Playlist : loop === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
            }
        }
    }

    // the smaller things, at the top right beside the title: another player, lyrics, what's this song
    Row {
        id: corner

        anchors.right: info.right
        y: info.y
        spacing: Style.gapXs

        IconButton {
            accent: tint.accentContainer
            accentContent: tint.accentContainerContent
            solidHover: false
            visible: Players.list.length > 1
            icon: "swap_horiz"
            size: 32
            onClicked: Players.cycle()
        }

        IconButton {
            accent: tint.accentContainer
            accentContent: tint.accentContainerContent
            solidHover: false
            visible: root.extras && Config.lyrics.enabled
            icon: "lyrics"
            size: 32
            toggled: Config.lyrics.panel
            onClicked: Config.lyrics.panel = !Config.lyrics.panel
        }

        // "what's this song?": listens a few seconds, the answer comes as a notification
        IconButton {
            accent: tint.accentContainer
            accentContent: tint.accentContainerContent
            solidHover: false
            visible: root.extras
            icon: Recognize.busy ? "hearing" : "graphic_eq"
            size: 32
            toggled: Recognize.busy
            enabled: !Recognize.busy
            onClicked: Recognize.start("")
        }
    }
}
