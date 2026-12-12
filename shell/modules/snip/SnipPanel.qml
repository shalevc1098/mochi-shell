pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.theme
import qs.components

// What the screen tools found: the picked area, the text read from it (editable; Copy takes
// your edits), and buttons to translate the text or search for it. Opens after picking in the
// "text" and "translate" modes.
Popout {
    id: root

    property bool copied: false
    property bool copiedTranslation: false
    property string choosing: "" // which language is being picked: "" | from | to

    onChoosingChanged: if (choosing)
        Qt.callLater(picker.open)

    name: "snip"
    align: "middle"
    scrim: true
    contentWidth: Config.panels.snipWidth
    contentHeight: body.implicitHeight + Style.gapXl * 2

    onOpened: {
        copied = false;
        copiedTranslation = false;
        choosing = "";
    }

    // the editor keeps its own text (so typing isn't fighting a binding); new reads replace it
    Connections {
        target: Snip

        function onTextChanged(): void {
            if (editor.text !== Snip.text)
                editor.text = Snip.text;
        }
    }

    Timer {
        id: copiedTimer

        interval: 1600
        onTriggered: {
            root.copied = false;
            root.copiedTranslation = false;
        }
    }

    Column {
        id: body

        x: Style.gapXl
        y: Style.gapXl
        width: parent.width - Style.gapXl * 2
        spacing: Style.gapLg

        Item {
            width: parent.width
            height: 48

            Rectangle {
                id: badge

                width: 48
                height: 48
                radius: 24
                color: Colors.primaryContainer

                Icon {
                    anchors.centerIn: parent
                    icon: "document_scanner"
                    size: 26
                    fill: 1
                    color: Colors.primaryContainerContent
                }
            }

            Column {
                anchors.left: badge.right
                anchors.leftMargin: Style.gapMd
                anchors.right: closeButton.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                MText {
                    text: "Text from the screen"
                    font.pixelSize: Style.textXl
                    font.weight: Font.DemiBold
                }
                MText {
                    width: parent.width
                    text: {
                        if (Snip.reading)
                            return "Reading…";
                        if (Snip.readError)
                            return Snip.readError;
                        const words = Snip.text.split(/\s+/).filter(w => w).length;
                        return words === 0 ? "No text found" : words === 1 ? "1 word" : `${words} words`;
                    }
                    color: Snip.readError ? Colors.error : Colors.surfaceVariantContent
                    font.pixelSize: Style.textXs
                }
            }

            IconButton {
                id: closeButton

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                icon: "close"
                onClicked: Ui.close()
            }
        }

        // the picked area
        Rectangle {
            readonly property real ratio: pic.implicitWidth > 0 ? pic.implicitHeight / pic.implicitWidth : 0.3

            width: parent.width
            height: Style.clamp((width - Style.gapSm * 2) * ratio + Style.gapSm * 2, 56, 200)
            radius: Style.radiusLg
            color: Colors.surfaceContainer

            Image {
                id: pic

                anchors.fill: parent
                anchors.margins: Style.gapSm
                source: Snip.image ? `file://${Snip.image}?${Snip.shots}` : ""
                fillMode: Image.PreserveAspectFit
                cache: false
                smooth: true
                mipmap: true
            }
        }

        // the text, editable
        Rectangle {
            width: parent.width
            height: Style.clamp(editor.implicitHeight + Style.gapMd * 2, 72, 260)
            radius: Style.radiusLg
            color: Colors.field
            border.width: editor.activeFocus ? 2 : 0
            border.color: Colors.primary

            Flickable {
                id: textFlick

                anchors.fill: parent
                anchors.margins: Style.gapMd
                contentHeight: editor.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                WheelScroll {
                    flickable: textFlick
                }

                TextEdit {
                    id: editor

                    // made when it opens (a PanelSlot): start from what was read
                    Component.onCompleted: text = Snip.text
                    width: textFlick.width
                    wrapMode: TextEdit.Wrap
                    selectByMouse: true
                    readOnly: Snip.reading
                    color: Colors.surfaceContent
                    selectionColor: Colors.primary
                    selectedTextColor: Colors.primaryContent
                    font.family: Style.font
                    font.pixelSize: Style.textMd
                    onTextChanged: if (activeFocus)
                        Snip.text = text
                    Keys.onEscapePressed: Ui.close()
                }
            }

            MText {
                anchors.centerIn: parent
                visible: editor.text === ""
                text: Snip.reading ? "Reading the text…" : "No text found in that area"
                color: Colors.surfaceVariantContent
            }
        }

        Flow {
            width: parent.width
            spacing: Style.gapSm

            MButton {
                text: root.copied ? "Copied" : "Copy"
                icon: root.copied ? "check" : "content_copy"
                variant: "filled"
                enabled: Snip.text !== ""
                opacity: enabled ? 1 : 0.4
                onClicked: {
                    Snip.copy(Snip.text);
                    root.copied = true;
                    copiedTimer.restart();
                }
            }
            MButton {
                text: "Translate"
                icon: "translate"
                variant: "tonal"
                enabled: Snip.text !== "" && !Snip.translating
                opacity: Snip.text !== "" ? 1 : 0.4
                onClicked: Snip.translate()
            }
            MButton {
                text: "Search"
                icon: "travel_explore"
                variant: "tonal"
                enabled: Snip.text !== ""
                opacity: enabled ? 1 : 0.4
                onClicked: Snip.searchText()
            }
            MButton {
                text: "Search image"
                icon: "image_search"
                variant: "tonal"
                onClicked: Snip.searchImage()
            }
        }

        // the translation
        Column {
            visible: Snip.wantsTranslation
            width: parent.width
            spacing: Style.gapSm

            // Translation      [German (detected) v] -> [English v]
            Item {
                width: parent.width
                height: 36

                MText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Translation"
                    font.weight: Font.DemiBold
                }

                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Style.gapXs

                    MButton {
                        text: Snip.source ? Snip.languageName(Snip.source) : Snip.detected ? `${Snip.languageName(Snip.detected)} (detected)` : "Detect language"
                        icon: root.choosing === "from" ? "expand_less" : "expand_more"
                        variant: root.choosing === "from" ? "tonal" : "outlined"
                        buttonHeight: 32
                        onClicked: root.choosing = root.choosing === "from" ? "" : "from"
                    }
                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        icon: "arrow_forward"
                        size: 18
                        color: Colors.surfaceVariantContent
                    }
                    MButton {
                        text: Snip.languageName(Snip.target)
                        icon: root.choosing === "to" ? "expand_less" : "expand_more"
                        variant: root.choosing === "to" ? "tonal" : "outlined"
                        buttonHeight: 32
                        onClicked: root.choosing = root.choosing === "to" ? "" : "to"
                    }
                }
            }

            LanguagePicker {
                id: picker

                visible: root.choosing !== ""
                width: parent.width
                allowDetect: root.choosing === "from"
                value: root.choosing === "from" ? Snip.source : Snip.target
                onPicked: code => {
                    if (root.choosing === "from")
                        Snip.setSource(code);
                    else
                        Snip.setTarget(code);
                    root.choosing = "";
                }
            }

            Rectangle {
                width: parent.width
                height: Style.clamp(translated.implicitHeight + Style.gapMd * 2, 72, 260)
                radius: Style.radiusLg
                color: Colors.surfaceContainer

                Flickable {
                    id: translatedFlick

                    anchors.fill: parent
                    anchors.margins: Style.gapMd
                    contentHeight: translated.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    WheelScroll {
                        flickable: translatedFlick
                    }

                    TextEdit {
                        id: translated

                        width: translatedFlick.width
                        wrapMode: TextEdit.Wrap
                        readOnly: true
                        selectByMouse: true
                        text: Snip.translation
                        color: Colors.surfaceContent
                        selectionColor: Colors.primary
                        selectedTextColor: Colors.primaryContent
                        font.family: Style.font
                        font.pixelSize: Style.textMd
                    }
                }

                MText {
                    anchors.centerIn: parent
                    visible: Snip.translation === ""
                    text: Snip.translating ? "Translating…" : Snip.translateError || "Press Translate"
                    color: Snip.translateError ? Colors.error : Colors.surfaceVariantContent
                }
            }

            MButton {
                visible: Snip.translation !== ""
                text: root.copiedTranslation ? "Copied" : "Copy translation"
                icon: root.copiedTranslation ? "check" : "content_copy"
                variant: "tonal"
                onClicked: {
                    Snip.copy(Snip.translation);
                    root.copiedTranslation = true;
                    copiedTimer.restart();
                }
            }
        }
    }
}
