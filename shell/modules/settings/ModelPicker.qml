pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Settings > AI chat > Model: the model's name, typed or picked from the provider's own list
// (fetched on demand; typing filters it).
Column {
    id: root

    readonly property bool listed: Ai.modelsFor === `${Ai.provider.id}|${Ai.base}` && Ai.models.length > 0
    readonly property string filter: field.text.trim().toLowerCase()
    readonly property var shown: !listed ? [] : filter === "" || filter === Ai.model.toLowerCase() ? Ai.models : Ai.models.filter(m => m.id.toLowerCase().includes(filter) || m.name.toLowerCase().includes(filter))

    width: parent?.width ?? 400
    spacing: Style.gapSm

    TextSetting {
        id: field

        value: Config.ai.model
        placeholder: Ai.provider.model || "the model's name"
        onCommitted: v => Config.ai.model = v.trim()
    }

    MButton {
        visible: !root.listed
        text: Ai.modelsLoading ? "Loading..." : "Show the models"
        icon: "list"
        variant: "outlined"
        buttonHeight: 32
        enabled: !Ai.modelsLoading
        onClicked: Ai.fetchModels()
    }

    MText {
        width: parent.width
        visible: Ai.modelsError !== ""
        text: Ai.modelsError
        color: Colors.error
        font.pixelSize: Style.textXs
        wrapMode: Text.Wrap
    }

    Rectangle {
        width: parent.width
        height: Math.min(260, models.contentHeight + Style.gapXs * 2)
        visible: root.listed
        radius: Style.radiusLg
        color: Colors.field

        ListView {
            id: models

            anchors.fill: parent
            anchors.margins: Style.gapXs
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: root.shown

            delegate: Rectangle {
                id: row

                required property var modelData
                readonly property bool chosen: modelData.id === Ai.model

                width: models.width
                height: 36
                radius: Style.radiusMd
                color: chosen ? Colors.selected : "transparent"

                MText {
                    anchors.left: parent.left
                    anchors.leftMargin: Style.gapMd
                    anchors.right: parent.right
                    anchors.rightMargin: Style.gapMd
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.name !== row.modelData.id ? `${row.modelData.name}  ·  ${row.modelData.id}` : row.modelData.id
                    color: row.chosen ? Colors.selectedContent : Colors.surfaceContent
                    font.pixelSize: Style.textSm
                    elide: Text.ElideRight
                }

                StateLayer {
                    color: Colors.surfaceContent
                    onClicked: Config.ai.model = row.modelData.id
                }
            }

            WheelScroll {
                flickable: models
            }
        }
    }
}
