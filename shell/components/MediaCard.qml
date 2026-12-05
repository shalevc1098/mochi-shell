import QtQuick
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
    // what the text, seek bar and buttons need at least; a small art size doesn't squeeze them
    readonly property real contentMin: title.implicitHeight + artist.implicitHeight + (seek.visible ? seek.height : 0) + controls.height + info.spacing * 3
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
        y: Style.gapMd
        height: root.innerHeight
        spacing: 2

        MText {
            id: title

            width: parent.width
            text: root.player?.trackTitle || "Nothing playing"
            font.pixelSize: Style.textLg
            font.weight: Font.DemiBold
        }

        MText {
            id: artist

            width: parent.width
            text: root.player?.trackArtist || root.player?.identity || ""
            color: Colors.surfaceVariantContent
            font.pixelSize: Style.textSm
        }

        Item {
            width: parent.width
            height: Math.max(0, root.innerHeight - root.contentMin)
        }

        MSlider {
            id: seek

            width: parent.width
            height: 14
            visible: (root.player?.lengthSupported ?? false) && (root.player?.length ?? 0) > 0
            live: false
            value: root.player?.position ?? 0
            to: Math.max(1, root.player?.length ?? 1)
            enabled: root.player?.canSeek ?? false
            onMoved: v => {
                if (root.player)
                    root.player.position = v;
            }
        }

        Row {
            id: controls

            spacing: Style.gapSm

            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: "skip_previous"
                size: 36
                enabled: root.player?.canGoPrevious ?? false
                onClicked: root.player?.previous()
            }

            IconButton {
                anchors.verticalCenter: parent.verticalCenter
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
                anchors.verticalCenter: parent.verticalCenter
                icon: "skip_next"
                size: 36
                enabled: root.player?.canGoNext ?? false
                onClicked: root.player?.next()
            }

            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: Players.list.length > 1
                icon: "swap_horiz"
                size: 36
                onClicked: Players.cycle()
            }

            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.extras && Config.lyrics.enabled
                icon: "lyrics"
                size: 36
                toggled: Config.lyrics.panel
                onClicked: Config.lyrics.panel = !Config.lyrics.panel
            }

            // "what's this song?": listens a few seconds, the answer comes as a notification
            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.extras
                icon: Recognize.busy ? "hearing" : "graphic_eq"
                size: 36
                toggled: Recognize.busy
                enabled: !Recognize.busy
                onClicked: Recognize.start("")
            }
        }
    }
}
