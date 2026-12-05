pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.theme
import qs.components

// The plugins found in ~/.config/mochi-shell/plugins (services/Plugins.qml): what each one adds
// and whether it loads, with buttons to open the folder and to reload mochi.
Column {
    id: root

    width: parent?.width ?? 400
    spacing: Style.gapSm

    MText {
        width: parent.width
        text: "Widgets written in QML, each in its own folder with a plugin.json (the README shows how). Their bar widgets show up in Layout's Add list, their desktop widgets under Look > Desktop widgets."
        color: Colors.surfaceVariantContent
        font.pixelSize: Style.textXs
        wrapMode: Text.Wrap
    }

    MText {
        visible: Plugins.list.length === 0
        topPadding: Style.gapXs
        bottomPadding: Style.gapXs
        text: "No plugins yet"
        color: Colors.surfaceVariantContent
        font.pixelSize: Style.textSm
    }

    Repeater {
        model: ScriptModel {
            values: Plugins.list
            objectProp: "id"
        }

        Rectangle {
            id: card

            required property var modelData
            readonly property var p: modelData
            readonly property var parts: [p.bar ? "Bar widget" : "", p.desktop ? "Desktop widget" : ""].filter(s => s)

            width: root.width
            height: body.height + Style.gapMd * 2
            radius: Style.radiusLg
            color: "transparent"
            border.width: 1
            border.color: p.error ? Colors.error : Colors.outlineVariant

            Column {
                id: body

                x: Style.gapMd
                y: Style.gapMd
                width: parent.width - Style.gapMd * 2
                spacing: 2

                IconLabel {
                    icon: card.p.error ? "extension_off" : card.p.icon
                    iconSize: 20
                    iconColor: card.p.error ? Colors.error : Colors.primary
                    text: card.p.name
                    font.weight: Font.Medium
                }
                MText {
                    visible: text !== ""
                    width: parent.width
                    text: card.p.description ?? ""
                    color: Colors.surfaceVariantContent
                    font.pixelSize: Style.textSm
                    wrapMode: Text.Wrap
                }
                MText {
                    width: parent.width
                    text: card.p.error ? card.p.error : card.parts.length ? `${card.parts.join(" · ")} · ${card.p.id}` : `Adds nothing yet: name a "bar" or "desktop" file in its plugin.json`
                    color: card.p.error ? Colors.error : Colors.surfaceVariantContent
                    font.pixelSize: Style.textXs
                    wrapMode: Text.Wrap
                }
            }
        }
    }

    Flow {
        width: parent.width
        spacing: Style.gapXs
        topPadding: Style.gapXs

        MButton {
            text: "Open the folder"
            icon: "folder_open"
            variant: "tonal"
            buttonHeight: 32
            onClicked: Apps.run(`mkdir -p '${Plugins.dir}' && xdg-open '${Plugins.dir}'`)
        }
        MButton {
            text: "Reload mochi"
            icon: "refresh"
            variant: "outlined"
            buttonHeight: 32
            onClicked: Plugins.reload()
        }
    }
}
