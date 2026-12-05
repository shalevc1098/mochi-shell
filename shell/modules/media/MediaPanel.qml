import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

Popout {
    id: root

    name: "media"
    contentWidth: Config.panels.mediaWidth
    contentHeight: 140 + Style.gapMd * 2 + Style.gapSm * 2

    MediaCard {
        anchors.fill: parent
        anchors.margins: Style.gapSm
        artSize: 140
        color: "transparent"
    }
}
