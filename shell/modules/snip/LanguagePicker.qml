pragma ComponentBehavior: Bound

import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// Picks a translation language out of everything Google Translate offers (~250): before you
// type, the current one, your recent picks and the common ones; type to search them all.
// Enter takes the first match.
Column {
    id: root

    property string value // a language code ("" with allowDetect: detect it)
    property bool allowDetect: false

    signal picked(string code)

    // fresh each time it's shown: no leftover search, typing goes straight in
    function open(): void {
        input.text = "";
        input.forceActiveFocus();
    }

    readonly property string query: input.text.trim().toLowerCase()
    readonly property var shown: {
        if (query === "") {
            const codes = [];
            const add = c => {
                if (c && !codes.some(x => Snip.sameLanguage(x, c)))
                    codes.push(c);
            };
            add(value);
            for (const c of Config.tools.translateRecent)
                add(c);
            add(Snip.regionLanguage);
            for (const c of Snip.commonCodes)
                add(c);
            const out = codes.map(code => ({
                        code,
                        name: Snip.languageName(code)
                    }));
            return allowDetect ? [
                {
                    code: "",
                    name: "Detect language"
                },
                ...out] : out;
        }
        // names starting with what you typed first, then names containing it, then codes
        const all = Snip.languageList;
        const starts = all.filter(l => l.name.toLowerCase().startsWith(query));
        const has = all.filter(l => !l.name.toLowerCase().startsWith(query) && l.name.toLowerCase().includes(query));
        const code = all.filter(l => l.code.toLowerCase() === query && !starts.includes(l) && !has.includes(l));
        return [...starts, ...has, ...code].slice(0, 48);
    }

    spacing: Style.gapSm

    // the full list is fetched only once a picker is really on screen (the settings page builds
    // this one long before anyone looks at it)
    onVisibleChanged: if (visible)
        Snip.ensureLanguages()
    // a picker built on a page that's already showing is visible from the start (no change to see)
    Component.onCompleted: if (visible)
        Snip.ensureLanguages()

    Rectangle {
        width: parent.width
        height: 40
        radius: 20
        color: Colors.field
        border.width: input.activeFocus ? 2 : 0
        border.color: Colors.primary

        Icon {
            id: searchIcon

            anchors.left: parent.left
            anchors.leftMargin: Style.gapMd
            anchors.verticalCenter: parent.verticalCenter
            icon: "search"
            size: 18
            color: Colors.surfaceVariantContent
        }

        TextInput {
            id: input

            anchors.left: searchIcon.right
            anchors.leftMargin: Style.gapSm
            anchors.right: parent.right
            anchors.rightMargin: Style.gapMd
            anchors.verticalCenter: parent.verticalCenter
            color: Colors.surfaceContent
            selectionColor: Colors.primary
            selectedTextColor: Colors.primaryContent
            font.family: Style.font
            font.pixelSize: Style.textMd
            clip: true
            onAccepted: if (root.shown.length && root.query !== "")
                root.picked(root.shown[0].code)
            Keys.onEscapePressed: Ui.close()

            MText {
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text === ""
                text: `Search ${Snip.languageList.length} languages`
                color: Colors.surfaceVariantContent
            }
        }
    }

    Flow {
        width: parent.width
        spacing: Style.gapXs

        Repeater {
            model: root.shown

            MButton {
                required property var modelData

                text: modelData.name
                variant: (modelData.code === "" ? root.value === "" : Snip.sameLanguage(root.value, modelData.code)) ? "filled" : "outlined"
                buttonHeight: 30
                onClicked: root.picked(modelData.code)
            }
        }
    }

    MText {
        visible: root.shown.length === 0
        text: "No language by that name"
        color: Colors.surfaceVariantContent
    }
}
