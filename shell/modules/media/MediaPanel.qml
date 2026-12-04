import QtQuick
import qs.services
import qs.theme
import qs.components

Popout {
    id: root

    name: "media"
    contentWidth: 460
    contentHeight: 140 + Style.gapMd * 2 + Style.gapSm * 2

    MediaCard {
        anchors.fill: parent
        anchors.margins: Style.gapSm
        artSize: 140
        color: "transparent"
    }
}
