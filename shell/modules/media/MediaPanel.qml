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
    contentHeight: card.height + Style.gapSm * 2 + (lyrics ? Config.panels.lyricsHeight + Style.gapSm : 0)

    Behavior on contentHeight {
        Anim {
            kind: "fast"
        }
    }

    MediaCard {
        id: card

        x: Style.gapSm
        y: Style.gapSm
        width: parent.width - Style.gapSm * 2
        artSize: 140
        color: "transparent"
        extras: true
    }

    LyricsView {
        anchors.top: card.bottom
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Style.gapSm
        width: parent.width
        visible: root.lyrics
        showing: root.open && root.lyrics
    }
}
