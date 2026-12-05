import QtQuick
import qs.theme
import qs.components

// Text field for a string setting. Commits on Enter or when focus leaves.
Rectangle {
    id: root

    property string value
    property string placeholder
    // an "add" field: empties itself once committed (it kept the text, and committing again when
    // it lost focus later undid what you had picked for the added app since)
    property bool clearOnCommit: false
    property bool password: false // shows dots
    readonly property alias text: field.text

    signal committed(string value)
    signal submitted // Enter

    function clear(): void {
        field.text = "";
        field.dirty = false;
    }

    // typing replaces the text binding, so the field stopped following the setting: a reset
    // arrow or a hand edit of the config left the old text showing, and it was saved back the
    // next time the field lost focus
    onValueChanged: if (!field.dirty)
        field.text = value

    width: parent?.width ?? 300
    height: 40
    radius: 20
    color: Colors.field
    border.width: field.activeFocus ? 2 : 0
    border.color: Colors.primary

    TextInput {
        id: field

        anchors.fill: parent
        anchors.leftMargin: Style.gapLg
        anchors.rightMargin: Style.gapLg
        verticalAlignment: TextInput.AlignVCenter
        text: root.value
        color: Colors.surfaceContent
        selectionColor: Colors.primary
        selectedTextColor: Colors.primaryContent
        font.family: Style.mono
        font.pixelSize: Style.textSm
        clip: true
        selectByMouse: true
        echoMode: root.password ? TextInput.Password : TextInput.Normal
        onAccepted: root.submitted()
        // typed since the last commit (not just focused: after Enter the field keeps the focus)
        property bool dirty: false

        onTextEdited: dirty = true
        onEditingFinished: {
            dirty = false;
            if (text !== root.value)
                root.committed(text);
            if (root.clearOnCommit)
                text = "";
        }

        MText {
            anchors.verticalCenter: parent.verticalCenter
            visible: field.text === "" && !field.activeFocus
            text: root.placeholder
            color: Colors.surfaceVariantContent
            font.pixelSize: Style.textSm
        }
    }
}
