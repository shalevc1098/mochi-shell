pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.config
import qs.services
import qs.theme
import qs.components

// Settings > System > Profiles: save what you have under a name, switch between them, undo a
// switch. Each is a file in ~/.config/mochi-shell/profiles (copy one to share it).
Column {
    id: root

    property string confirming: "" // the profile whose delete button asks "sure?"
    property string comparing: ""  // the profile whose differences are listed

    // what switching to a profile would change: [{ path, from, to }] (`now` and `next` are the
    // two files, parsed)
    function differences(now: var, next: var): var {
        const out = [];
        const plain = v => v !== null && typeof v === "object" && !Array.isArray(v);
        const walk = (a, b, path) => {
            if (plain(a) && plain(b)) {
                for (const k of new Set([...Object.keys(a), ...Object.keys(b)]))
                    walk(a[k], b[k], path ? `${path}.${k}` : k);
            } else if (b !== undefined && JSON.stringify(a) !== JSON.stringify(b)) {
                out.push({
                    path,
                    from: a,
                    to: b
                });
            }
        };
        walk(now, next, "");
        return out;
    }
    function shortValue(v: var): string {
        const t = v === undefined ? "(none)" : JSON.stringify(v);
        return t.length > 28 ? `${t.slice(0, 27)}…` : t;
    }

    width: parent?.width ?? 400
    spacing: Style.gapSm

    MText {
        width: parent.width
        text: "A profile is a copy of all your settings: bar, colors, widgets, everything. Switching keeps what you had, so you can undo it."
        color: Colors.surfaceVariantContent
        font.pixelSize: Style.textXs
        wrapMode: Text.Wrap
    }

    // a name, then save
    Item {
        width: parent.width
        height: 44

        Rectangle {
            anchors.left: parent.left
            anchors.right: saveButton.left
            anchors.rightMargin: Style.gapSm
            anchors.verticalCenter: parent.verticalCenter
            height: 40
            radius: height / 2
            color: Colors.field
            border.width: nameField.activeFocus ? 2 : 0
            border.color: Colors.primary

            TextInput {
                id: nameField

                anchors.fill: parent
                anchors.leftMargin: Style.gapLg
                anchors.rightMargin: Style.gapLg
                verticalAlignment: TextInput.AlignVCenter
                color: Colors.surfaceContent
                selectionColor: Colors.primary
                selectedTextColor: Colors.primaryContent
                font.family: Style.font
                font.pixelSize: Style.textMd
                clip: true
                selectByMouse: true
                onAccepted: saveButton.clicked()

                MText {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: nameField.text === ""
                    text: "Name, e.g. Work or Gaming"
                    color: Colors.surfaceVariantContent
                }
            }
        }

        MButton {
            id: saveButton

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            enabled: Profiles.clean(nameField.text) !== ""
            opacity: enabled ? 1 : 0.5
            text: Profiles.names.includes(Profiles.clean(nameField.text)) ? "Save over it" : "Save current setup"
            icon: "save"
            variant: "filled"
            onClicked: {
                Profiles.save(nameField.text);
                nameField.text = "";
            }
        }
    }

    MText {
        visible: Profiles.names.length === 0
        topPadding: Style.gapXs
        text: "No profiles yet"
        color: Colors.surfaceVariantContent
        font.pixelSize: Style.textSm
    }

    Repeater {
        model: Profiles.names

        Rectangle {
            id: card

            required property string modelData
            readonly property bool inUse: Profiles.current === modelData
            readonly property bool open: root.comparing === modelData
            property var changes: []

            function compare(): void {
                const now = nowFile.text(), next = profileFile.text();
                if (now === "" || next === "")
                    return; // the other one is still loading
                try {
                    changes = root.differences(JSON.parse(now), JSON.parse(next));
                } catch (e) {
                    changes = null;
                }
            }

            width: root.width
            height: 52 + (open ? changeList.implicitHeight + Style.gapSm : 0)
            clip: true
            radius: Style.radiusLg
            color: "transparent"
            border.width: 1
            border.color: inUse ? Colors.primary : Colors.outlineVariant

            // read when compared (both again each time, so it's what they are now)
            FileView {
                id: profileFile

                path: card.open ? Profiles.fileOf(card.modelData) : ""
                printErrors: false
                watchChanges: true
                onFileChanged: reload()
                onLoaded: card.compare()
            }
            FileView {
                id: nowFile

                path: card.open ? Config.path : ""
                printErrors: false
                watchChanges: true
                onFileChanged: reload()
                onLoaded: card.compare()
            }

            Column {
                id: changeList

                x: Style.gapMd
                y: 52
                width: parent.width - Style.gapMd * 2
                spacing: 2

                MText {
                    visible: card.changes === null || card.changes.length === 0
                    text: card.changes === null ? "Couldn't read this profile" : "Same as what you have now"
                    color: Colors.surfaceVariantContent
                    font.pixelSize: Style.textSm
                }
                Repeater {
                    model: (card.changes ?? []).slice(0, 40)

                    Item {
                        id: change

                        required property var modelData

                        width: changeList.width
                        height: 22

                        MText {
                            width: parent.width * 0.5 - Style.gapSm
                            anchors.verticalCenter: parent.verticalCenter
                            text: change.modelData.path
                            elide: Text.ElideMiddle
                            font.family: Style.mono
                            font.pixelSize: Style.textXs
                            color: Colors.surfaceVariantContent
                        }
                        MText {
                            x: parent.width * 0.5
                            width: parent.width * 0.5
                            anchors.verticalCenter: parent.verticalCenter
                            text: `${root.shortValue(change.modelData.from)}  →  ${root.shortValue(change.modelData.to)}`
                            elide: Text.ElideRight
                            font.family: Style.mono
                            font.pixelSize: Style.textXs
                        }
                    }
                }
                MText {
                    visible: (card.changes ?? []).length > 40
                    text: `and ${(card.changes ?? []).length - 40} more`
                    color: Colors.surfaceVariantContent
                    font.pixelSize: Style.textXs
                }
            }

            IconLabel {
                x: Style.gapMd
                y: (52 - height) / 2
                icon: "style"
                iconSize: 20
                iconFill: card.inUse ? 1 : 0
                iconColor: card.inUse ? Colors.primary : Colors.surfaceVariantContent
                text: card.inUse ? `${card.modelData}  ·  in use` : card.modelData
                font.weight: Font.Medium
            }

            Row {
                anchors.right: parent.right
                anchors.rightMargin: Style.gapSm
                y: (52 - height) / 2
                spacing: Style.gapXs

                MButton {
                    anchors.verticalCenter: parent.verticalCenter
                    text: card.open ? "Hide" : "Compare"
                    icon: "difference"
                    variant: "text"
                    buttonHeight: 32
                    onClicked: root.comparing = card.open ? "" : card.modelData
                }
                MButton {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Switch to it"
                    icon: "swap_horiz"
                    variant: "tonal"
                    buttonHeight: 32
                    onClicked: Profiles.apply(card.modelData)
                }
                MButton {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Save over"
                    icon: "save"
                    variant: "text"
                    buttonHeight: 32
                    onClicked: Profiles.save(card.modelData)
                }
                MButton {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.confirming === card.modelData ? "Sure?" : ""
                    icon: "delete"
                    variant: root.confirming === card.modelData ? "filled" : "text"
                    buttonHeight: 32
                    onClicked: {
                        if (root.confirming === card.modelData) {
                            Profiles.remove(card.modelData);
                            root.confirming = "";
                        } else {
                            root.confirming = card.modelData;
                            confirmTimer.restart();
                        }
                    }
                }
            }
        }
    }

    Timer {
        id: confirmTimer

        interval: 4000
        onTriggered: root.confirming = ""
    }

    Flow {
        width: parent.width
        spacing: Style.gapXs
        topPadding: Style.gapXs

        MButton {
            visible: Profiles.canUndo
            text: "Undo the switch"
            icon: "undo"
            variant: "tonal"
            buttonHeight: 32
            onClicked: Profiles.undo()
        }
        MButton {
            text: "Open the folder"
            icon: "folder_open"
            variant: "outlined"
            buttonHeight: 32
            onClicked: Apps.run(`mkdir -p '${Profiles.dir}' && xdg-open '${Profiles.dir}'`)
        }
    }
}
