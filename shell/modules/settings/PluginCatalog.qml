pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.theme
import qs.components

// Settings > Plugins > Get plugins: the catalog (services/Plugins.qml), each plugin with an
// install / update / remove button. Loaded when the page first shows, and on Refresh.
Column {
    id: root

    width: parent?.width ?? 400
    spacing: Style.gapSm

    Component.onCompleted: if (Plugins.catalog.length === 0 && !Plugins.catalogLoading)
        Plugins.fetchCatalog()

    Item {
        width: parent.width
        height: Math.max(note.height, refresh.height)

        MText {
            id: note

            width: parent.width - refresh.width - Style.gapMd
            anchors.verticalCenter: parent.verticalCenter
            text: "A plugin is code that runs inside your shell: install the ones you trust."
            color: Colors.surfaceVariantContent
            font.pixelSize: Style.textXs
            wrapMode: Text.Wrap
        }

        MButton {
            id: refresh

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: Plugins.catalogLoading ? "Loading..." : "Refresh"
            icon: "refresh"
            variant: "outlined"
            buttonHeight: 32
            enabled: !Plugins.catalogLoading
            onClicked: Plugins.fetchCatalog()
        }
    }

    MText {
        visible: text !== ""
        width: parent.width
        text: Plugins.catalogError || (!Plugins.catalogLoading && Plugins.catalog.length === 0 ? "Nothing in the catalog yet" : "")
        color: Plugins.catalogError ? Colors.error : Colors.surfaceVariantContent
        font.pixelSize: Style.textSm
        wrapMode: Text.Wrap
    }

    Repeater {
        model: ScriptModel {
            values: Plugins.catalog
            objectProp: "id"
        }

        Rectangle {
            id: card

            required property var modelData
            readonly property var have: Plugins.installed[modelData.id]
            readonly property bool isInstalled: have !== undefined
            readonly property bool stale: isInstalled && String(modelData.version ?? "") !== have
            // a folder of that name you made yourself: installing would replace it
            readonly property bool taken: !isInstalled && Plugins.find(modelData.id) !== null
            readonly property bool busy: Plugins.working === modelData.id
            readonly property string failure: Plugins.failures[modelData.id] ?? ""

            width: root.width
            height: body.height + Style.gapMd * 2
            radius: Style.radiusLg
            color: "transparent"
            border.width: 1
            border.color: Colors.outlineVariant

            Icon {
                id: icon

                x: Style.gapMd
                y: Style.gapMd + 2
                icon: card.modelData.icon || "extension"
                size: 24
                color: Colors.primary
            }

            Column {
                id: body

                anchors.left: icon.right
                anchors.leftMargin: Style.gapMd
                anchors.right: buttons.left
                anchors.rightMargin: Style.gapMd
                y: Style.gapMd
                spacing: 2

                MText {
                    width: parent.width
                    text: card.modelData.name || card.modelData.id
                    font.weight: Font.Medium
                    elide: Text.ElideRight
                }
                MText {
                    width: parent.width
                    visible: text !== ""
                    text: [card.modelData.author ? `by ${card.modelData.author}` : "", card.isInstalled ? (card.stale ? "an update is ready" : "installed") : card.taken ? "you have a plugin with this name" : ""].filter(t => t).join(" · ")
                    color: Colors.surfaceVariantContent
                    font.pixelSize: Style.textXs
                }
                MText {
                    width: parent.width
                    visible: text !== ""
                    text: card.modelData.description ?? ""
                    color: Colors.surfaceVariantContent
                    font.pixelSize: Style.textSm
                    wrapMode: Text.Wrap
                }
                MText {
                    width: parent.width
                    visible: card.failure !== ""
                    text: card.failure
                    color: Colors.error
                    font.pixelSize: Style.textXs
                    wrapMode: Text.Wrap
                }
            }

            Row {
                id: buttons

                anchors.right: parent.right
                anchors.rightMargin: Style.gapMd
                anchors.verticalCenter: parent.verticalCenter
                spacing: Style.gapXs

                MButton {
                    visible: !card.isInstalled || card.stale
                    enabled: !card.taken && Plugins.working === ""
                    text: card.busy ? "Working..." : card.stale ? "Update" : "Install"
                    icon: card.stale ? "update" : "download"
                    variant: "filled"
                    buttonHeight: 32
                    onClicked: Plugins.install(card.modelData)
                }
                IconButton {
                    visible: card.isInstalled
                    enabled: Plugins.working === ""
                    size: 32
                    icon: "delete"
                    onClicked: Plugins.remove(card.modelData.id)
                }
            }
        }
    }
}
