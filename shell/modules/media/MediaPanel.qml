import QtQuick
import QtQuick.Effects
import qs.config
import qs.services
import qs.theme
import qs.components

// The player, with the song's lyrics under it (services/Lyrics.qml).
Popout {
    id: root

    readonly property bool lyrics: Config.lyrics.enabled && Config.lyrics.panel && Players.active !== null

    name: "media"
    contentWidth: Config.panels.mediaWidth
    contentHeight: card.height + (lyrics ? (lyricsView.found ? Config.panels.lyricsHeight : lyricsView.noteHeight) + Style.gapSm : 0)
    // opens at its final height and colors: a song's lyrics still being looked up (from the
    // cache, mostly) or its cover still loading hold the growing for a moment (Popout.preparing)
    preparing: (lyrics && Lyrics.status === "loading") || card.tones.busy

    Spring on contentHeight {
        kind: "fast"
    }

    // the cover, blurred, behind the player (media.coverBackdrop), under the panel's own color so
    // text reads on any cover. Same address and size as the card's art: one download for both.
    backdrop: Item {
        anchors.fill: parent
        opacity: art.status === Image.Ready ? 1 : 0

        Behavior on opacity {
            Anim {
                kind: "effect"
            }
        }

        Image {
            id: art

            anchors.fill: parent
            source: Config.media.coverBackdrop ? (Players.active?.trackArtUrl ?? "") : ""
            sourceSize: Qt.size(256, 256)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: false
        }

        MultiEffect {
            anchors.fill: parent
            source: art
            // no padding: blurred into a transparent border, the edges faded and let the
            // panel's color through at the sides
            autoPaddingEnabled: false
            blurEnabled: true
            blurMax: 64
            // past blurMax: at 64 px the faces and dark hair stayed as smudges that read as
            // shadows behind the buttons; a soft wash of the cover's colors is all it's for
            blurMultiplier: 3
            blur: 1
            // flatter: a pale corner of the cover showed as a lighter strip around the album art
            // and read as a border
            contrast: -0.5
        }

        Rectangle {
            anchors.fill: parent
            color: Colors.panel
            opacity: 0.68
        }
    }

    MediaCard {
        id: card

        // the card pads itself: a margin around it too left a wide empty band under the buttons
        width: parent.width
        artSize: 140
        color: "transparent"
        extras: true
        coverColors: true
        animateColors: root.ready
    }

    LyricsView {
        id: lyricsView

        anchors.top: card.bottom
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Style.gapSm
        width: parent.width
        visible: root.lyrics
        showing: root.open && root.lyrics
        accent: card.tones.accent
    }
}
