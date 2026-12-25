import QtQuick
import qs.services

// Holds one panel (a Popout) and makes it only when it's asked for. Every panel on every screen,
// made at startup and never opened, held about half of mochi's memory (~220 MB of ~430). It's
// made when it opens and let go a while after it's gone: opened again by then it's still there,
// so going back and forth stays instant.
Loader {
    id: root

    required property string name
    required property string screenName
    // made soon after the bar is up and kept: for something that has to work before it's ever opened
    property bool always: false
    // the screen edge the bar is on, for the panel (Popout reads it from its parent)
    readonly property string barSide: parent?.barSide ?? ""
    readonly property bool wanted: Ui.panel === name && Ui.screen === screenName
    property bool kept: false

    anchors.fill: parent
    // `kept` holds it from being asked for until a minute after it's gone (closing included); the
    // panel's own `active` isn't read here: it goes away with the panel, a binding loop
    active: (always && Ui.panelsAhead) || wanted || kept

    onWantedChanged: if (wanted) {
        kept = true;
        release.stop();
    }

    // Ui.open only opens panels it knows of: the slot tells it, as the panel isn't made yet
    Component.onCompleted: if (!Ui.known[name]) {
        const k = Object.assign({}, Ui.known);
        k[name] = true;
        Ui.known = k;
    }

    Connections {
        target: root.item
        ignoreUnknownSignals: true

        // closed and done animating away
        function onHidden(): void {
            release.restart();
        }
    }

    Timer {
        id: release

        interval: 60000
        onTriggered: if (!root.wanted && !(root.item?.active ?? false))
            root.kept = false
    }
}
