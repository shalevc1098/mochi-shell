pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.theme
import qs.components

// The AI chat: a sidebar (right of the screen when opened without a chip) with the conversation
// and a box to ask in. Enter sends, Shift + Enter starts a new line. Talks to the provider set
// in Settings > AI chat (services/Ai.qml).
Popout {
    id: root

    readonly property real pad: Style.gapLg

    name: "ai"
    fallbackAlign: "right"
    contentWidth: Config.panels.aiWidth
    // 0: as tall as the screen allows (Popout keeps it on the screen)
    contentHeight: Config.panels.aiHeight > 0 ? Config.panels.aiHeight : 100000

    onOpened: {
        Ai.checkKey(Ai.provider.id);
        focusTimer.restart();
    }

    Timer {
        id: focusTimer

        interval: 60
        onTriggered: input.forceActiveFocus()
    }

    // A Markdown TextEdit indents lists by Qt's fixed 40 px a level (far too wide for a chat
    // column) and sets paragraphs with no space between them, and neither can be changed there.
    // So answers are drawn as HTML: this one reads the Markdown and, switched to rich text, hands
    // it back as HTML, where list items and paragraphs get our own spacing.
    TextEdit {
        id: mdReader

        visible: false
        textFormat: TextEdit.MarkdownText
    }

    function answerHtml(md: string): string {
        if (md === "")
            return "";
        mdReader.text = md;
        mdReader.textFormat = TextEdit.RichText;
        const html = mdReader.text;
        mdReader.text = "";
        mdReader.textFormat = TextEdit.MarkdownText;
        // a list item's left margin adds to the 40 px of its level (and a nested item's to its
        // parent's), so the same pull on every item makes each level this much deeper
        const step = Math.round(Style.textMd * 1.6);
        const item = Math.round(Style.gapXs / 2);
        return html.replace(/<body style="[^"]*">/, "<body>") // mdReader's own font
            .replace(/(<li style="[^"]*?)margin-top:\d+px; margin-bottom:\d+px; margin-left:0px;/g, `$1margin-top:${item}px; margin-bottom:${item}px; margin-left:${step - 40}px;`)
            .replace(/(<p style="[^"]*?)margin-top:\d+px; margin-bottom:\d+px;/g, `$1margin-top:${Style.gapSm}px; margin-bottom:${Style.gapSm}px;`);
    }

    // An answer still coming in can stop mid-marker ("**Lyr"): Markdown only makes that bold once
    // the closing "**" arrives, so the asterisks flashed up until then. Like other chat apps, the
    // drawing closes what's open on the last line (bold, italics, code, strikethrough, a code
    // block), drops a marker that has nothing after it yet and shows a half-written link as its
    // label. The saved text stays as written.
    function closeOpen(md: string): string {
        const fences = md.match(/^ {0,3}(`{3,}|~{3,})/gm) ?? [];
        if (fences.length % 2)
            return md + "\n" + fences[fences.length - 1].trim();
        const cut = md.lastIndexOf("\n") + 1;
        const line = md.slice(cut).replace(/\[([^\]]*)\]\([^)]*$/, "$1");
        const lead = line.match(/^\s*(?:(?:[-*+]|\d+[.)])\s+|#{1,6}\s+|>\s*)*/)[0]; // a list bullet isn't a marker
        let body = line.slice(lead.length);
        const open = [];
        let dangling = -1;
        for (let i = 0; i < body.length;) {
            const c = body[i];
            const top = open[open.length - 1];
            if (c === "\\") {
                i += 2;
                continue;
            }
            if (c === "`") {
                top === "`" ? open.pop() : open.push("`");
                i++;
                continue;
            }
            if (top === "`" || (c !== "*" && c !== "~")) {
                i++;
                continue;
            }
            let n = 1;
            while (body[i + n] === c)
                n++;
            const marks = c === "~" ? (n >= 2 ? ["~~"] : []) : n === 1 ? ["*"] : n === 2 ? ["**"] : top === "*" ? ["*", "**"] : ["**", "*"];
            const next = body[i + n];
            for (const m of marks) {
                if (open[open.length - 1] === m)
                    open.pop();
                else if (next === undefined)
                    dangling = i;
                else if (!/\s/.test(next)) // "2 * 3" opens nothing
                    open.push(m);
            }
            i += n;
        }
        if (dangling >= 0)
            body = body.slice(0, dangling);
        const closing = open.reverse().join("");
        // trimmed first: a closing marker right after a space doesn't close anything
        const drawn = lead + (closing ? body.replace(/\s+$/, "") + closing : body);
        // A line that's only a marker so far ("-", "1.", "##", "===") waits for its words: a lone
        // "-" or "=" under a line of text made that line a big heading for a moment.
        return md.slice(0, cut) + (/^\s*(?:[-+*=_#>]+|\d+[.)])\s*$/.test(drawn) ? "" : drawn);
    }

    function openSettings(): void {
        Ui.settingsPage = "ai";
        Ui.open("settings", root.screenName, undefined);
    }

    // --- the header ---
    Item {
        id: header

        x: root.pad
        y: root.pad
        width: parent.width - root.pad * 2
        height: 40

        Icon {
            id: spark

            anchors.verticalCenter: parent.verticalCenter
            icon: "auto_awesome"
            size: 24
            fill: Ai.busy ? 1 : 0
            color: Colors.primary
        }

        Column {
            anchors.left: spark.right
            anchors.leftMargin: Style.gapMd
            anchors.right: buttons.left
            anchors.rightMargin: Style.gapSm
            anchors.verticalCenter: parent.verticalCenter

            MText {
                width: parent.width
                text: "AI chat"
                font.pixelSize: Style.textLg
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            MText {
                width: parent.width
                text: `${Ai.provider.name} · ${Ai.model || "no model picked"}`
                color: Colors.surfaceVariantContent
                font.pixelSize: Style.textXs
                elide: Text.ElideRight
            }
        }

        Row {
            id: buttons

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.gapXs

            IconButton {
                icon: "edit_square"
                size: 36
                enabled: Ai.chat.count > 0
                onClicked: {
                    Ai.newChat();
                    input.forceActiveFocus();
                }
            }
            IconButton {
                icon: "tune"
                size: 36
                onClicked: root.openSettings()
            }
        }
    }

    // --- nothing asked yet ---
    Column {
        anchors.centerIn: list
        width: list.width - Style.gapXl * 2
        spacing: Style.gapSm
        visible: Ai.chat.count === 0

        Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            icon: "auto_awesome"
            size: 40
            color: Colors.primary
        }
        MText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: Ai.missing === "key" ? `Add your ${Ai.provider.name} API key to start` : Ai.missing === "model" ? "Pick a model to start" : Ai.missing === "base" ? "Add the service's address to start" : "Ask anything"
            font.pixelSize: Style.textLg
            wrapMode: Text.Wrap
        }
        MText {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            visible: Ai.missing === ""
            text: "Your questions go to " + Ai.provider.name + (Config.ai.keepChat ? "; the chat is kept until you start a new one." : ".")
            color: Colors.surfaceVariantContent
            font.pixelSize: Style.textSm
            wrapMode: Text.Wrap
        }
        Item {
            width: 1
            height: Style.gapSm
            visible: Ai.missing !== ""
        }
        MButton {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: Ai.missing !== ""
            text: "Open settings"
            icon: "tune"
            variant: "tonal"
            onClicked: root.openSettings()
        }
    }

    // --- the conversation ---
    ListView {
        id: list

        // follows the answer as it grows, unless you scrolled up to read
        property bool stick: true

        anchors.top: header.bottom
        anchors.topMargin: Style.gapMd
        anchors.bottom: box.top
        anchors.bottomMargin: Style.gapMd
        x: root.pad
        width: parent.width - root.pad * 2
        clip: true
        spacing: Style.gapLg
        model: Ai.chat
        boundsBehavior: Flickable.StopAtBounds
        onMovementEnded: stick = atYEnd
        onContentHeightChanged: if (stick)
            positionViewAtEnd()
        onCountChanged: {
            stick = true;
            positionViewAtEnd();
        }
        Component.onCompleted: positionViewAtEnd()

        delegate: Item {
            id: msg

            required property int index
            required property string role
            required property string text
            required property string by
            required property string note
            required property string error
            readonly property bool mine: role === "user"
            readonly property bool last: index === Ai.chat.count - 1
            readonly property bool writing: last && Ai.busy && !mine

            width: list.width
            height: mine ? bubble.height : answer.height

            // what you asked: a bubble on the right
            MText {
                id: measure

                visible: false
                text: msg.text
                font.pixelSize: Style.textMd
            }
            Rectangle {
                id: bubble

                visible: msg.mine
                anchors.right: parent.right
                width: Math.min(parent.width * 0.85, measure.implicitWidth + Style.gapLg * 2 + 2)
                height: asked.height + Style.gapMd * 2
                radius: Style.radiusLg
                bottomRightRadius: Style.radiusXs
                color: Colors.primaryContainer

                TextEdit {
                    id: asked

                    x: Style.gapLg
                    y: Style.gapMd
                    width: parent.width - Style.gapLg * 2
                    text: msg.mine ? msg.text : ""
                    readOnly: true
                    selectByMouse: true
                    wrapMode: TextEdit.Wrap
                    color: Colors.primaryContainerContent
                    selectionColor: Colors.primary
                    selectedTextColor: Colors.primaryContent
                    font.family: Style.font
                    font.pixelSize: Style.textMd
                }
            }

            // the answer: plain text on the panel, Markdown drawn
            Column {
                id: answer

                visible: !msg.mine
                width: parent.width
                spacing: Style.gapSm

                TextEdit {
                    // set on each change, not bound: a binding would also follow mdReader's text and loop
                    readonly property string md: msg.mine ? "" : msg.text
                    readonly property bool coming: msg.writing

                    function draw(): void {
                        text = root.answerHtml(coming ? root.closeOpen(md) : md);
                    }

                    onMdChanged: draw()
                    onComingChanged: draw()
                    Component.onCompleted: draw()
                    width: parent.width
                    visible: md !== ""
                    textFormat: TextEdit.RichText
                    readOnly: true
                    selectByMouse: true
                    wrapMode: TextEdit.Wrap
                    color: Colors.surfaceContent
                    selectionColor: Colors.primary
                    selectedTextColor: Colors.primaryContent
                    font.family: Style.font
                    font.pixelSize: Style.textMd
                    onLinkActivated: link => Hypr.exec(`xdg-open ${Apps.shellQuote([link])}`)

                    HoverHandler {
                        cursorShape: parent.hoveredLink ? Qt.PointingHandCursor : Qt.IBeamCursor
                    }
                }

                // waiting for the first words
                Row {
                    visible: msg.writing && msg.text === ""
                    spacing: Style.gapSm

                    Repeater {
                        model: 3

                        Rectangle {
                            id: dot

                            required property int index

                            anchors.verticalCenter: parent.verticalCenter
                            width: 8
                            height: 8
                            radius: 4
                            color: Colors.primary

                            SequentialAnimation on opacity {
                                running: msg.writing && msg.text === "" && root.open
                                loops: Animation.Infinite
                                PauseAnimation {
                                    duration: dot.index * 150
                                }
                                NumberAnimation {
                                    from: 0.25
                                    to: 1
                                    duration: 350
                                }
                                NumberAnimation {
                                    from: 1
                                    to: 0.25
                                    duration: 350
                                }
                                PauseAnimation {
                                    duration: (2 - dot.index) * 150
                                }
                            }
                        }
                    }
                    // always in the row, faded out while it doesn't apply: an empty label left the
                    // row, which then shrank to the dots' height and moved them up and down
                    MText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Thinking..."
                        opacity: Ai.thinking ? 1 : 0
                        color: Colors.surfaceVariantContent
                        font.pixelSize: Style.textSm

                        Behavior on opacity {
                            Anim {
                                kind: "effectFast"
                            }
                        }
                    }
                }

                MText {
                    width: parent.width
                    visible: text !== ""
                    text: msg.note === "declined" ? "The model declined to answer this." : msg.note === "error" ? (msg.error || "Something went wrong") : msg.note === "stopped" ? "Stopped" : msg.note === "cut" ? "The answer hit its length limit" : ""
                    color: msg.note === "error" || msg.note === "declined" ? Colors.error : Colors.surfaceVariantContent
                    font.pixelSize: Style.textSm
                    wrapMode: Text.Wrap
                }

                Row {
                    visible: !msg.writing && (msg.text !== "" || msg.last)
                    spacing: Style.gapXs

                    IconButton {
                        visible: msg.text !== ""
                        icon: "content_copy"
                        size: 28
                        onClicked: Ai.copy(msg.index)
                    }
                    IconButton {
                        visible: msg.last
                        icon: "refresh"
                        size: 28
                        onClicked: Ai.retry()
                    }
                    MText {
                        anchors.verticalCenter: parent.verticalCenter
                        // the model that answered, when it isn't the one asked (a refusal re-run elsewhere)
                        visible: msg.by !== "" && msg.by !== Ai.model
                        text: msg.by
                        color: Colors.surfaceVariantContent
                        font.pixelSize: Style.textXs
                    }
                }
            }
        }

        WheelScroll {
            flickable: list
            onScrolled: atEnd => list.stick = atEnd
        }
    }

    // --- the question box ---
    Rectangle {
        id: box

        readonly property real maxText: Style.textMd * 1.4 * 6

        x: root.pad
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.pad
        width: parent.width - root.pad * 2
        height: Math.max(52, Math.min(input.implicitHeight, maxText) + Style.gapMd * 2)
        radius: Math.min(26, height / 2)
        color: Colors.field
        border.width: input.activeFocus ? 2 : 0
        border.color: Colors.primary

        Flickable {
            id: scroller

            anchors.left: parent.left
            anchors.leftMargin: Style.gapLg
            anchors.right: send.left
            anchors.rightMargin: Style.gapSm
            anchors.verticalCenter: parent.verticalCenter
            height: Math.min(input.implicitHeight, box.maxText)
            contentHeight: input.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            WheelScroll {
                flickable: scroller
            }

            TextEdit {
                id: input

                width: scroller.width
                wrapMode: TextEdit.Wrap
                color: Colors.surfaceContent
                selectionColor: Colors.primary
                selectedTextColor: Colors.primaryContent
                font.family: Style.font
                font.pixelSize: Style.textMd
                selectByMouse: true
                // keeps the line being typed in view
                onCursorRectangleChanged: {
                    if (cursorRectangle.y < scroller.contentY)
                        scroller.contentY = cursorRectangle.y;
                    else if (cursorRectangle.y + cursorRectangle.height > scroller.contentY + scroller.height)
                        scroller.contentY = cursorRectangle.y + cursorRectangle.height - scroller.height;
                }
                Keys.onEscapePressed: Ui.close()
                Keys.onReturnPressed: event => root.enter(event)
                Keys.onEnterPressed: event => root.enter(event)

                MText {
                    visible: input.text === ""
                    text: Ai.busy ? "Writing..." : `Ask ${Ai.provider.label}`
                    color: Colors.surfaceVariantContent
                }
            }
        }

        IconButton {
            id: send

            anchors.right: parent.right
            anchors.rightMargin: (52 - size) / 2
            anchors.bottom: parent.bottom
            anchors.bottomMargin: (52 - size) / 2
            size: 36
            variant: "filled"
            icon: Ai.busy ? "stop" : "arrow_upward"
            enabled: Ai.busy || (input.text.trim() !== "" && Ai.missing === "")
            onClicked: root.submit()
        }
    }

    function enter(event: var): void {
        if (event.modifiers & Qt.ShiftModifier) {
            event.accepted = false; // a new line
            return;
        }
        event.accepted = true;
        if (!Ai.busy)
            submit();
    }

    function submit(): void {
        if (Ai.busy) {
            Ai.stop();
            return;
        }
        if (Ai.missing !== "" || input.text.trim() === "")
            return;
        Ai.send(input.text);
        input.text = "";
    }
}
