import QtQuick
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
