import QtQuick
import qs.config
import qs.theme
import qs.components
import "SearchWords.js" as SearchWords

// A titled group of settings rows, with a reset button for everything inside it.
Column {
    id: root

    property string title
    property string icon
    // only shown with Settings' "Advanced" switch on (fine sizes and such), or the page's own
    // "Advanced options" button (`showAdvanced` on an item around it)
    property bool advanced: false
    property Item host: null
    default property alias rows: body.data
    readonly property var keys: {
        const out = [];
        for (const c of body.children)
            if (c.isSettingRow)
                out.push(...c.keys);
        return out;
    }
    // (what Nix sets doesn't count: resetting can't change it)
    readonly property bool changed: keys.length > 0 && Config.anyChanged(keys.filter(k => !Config.fromNix([k])))

    visible: (!advanced || Config.appearance.advancedSettings || (host?.showAdvanced ?? false)) && !searchHidden

    // Settings' search shows pages with only what matches: a section whose title (or page)
    // matches stays whole, otherwise just its matching rows; the rest is put aside. The search
    // comes from an item around it with `searchQuery` (and `searchContext`: the page's name).
    property bool searchHidden: false

    Item {
        id: putAside

        visible: false
    }

    function hasRow(item: var, depth: int): bool {
        return !!item && (item.isSettingRow === true || (depth < 4 && Array.from(item.children ?? []).some(c => hasRow(c, depth + 1))));
    }

    Component.onCompleted: {
        let h = parent;
        while (h && h.showAdvanced === undefined)
            h = h.parent;
        host = h;
        let p = parent;
        while (p && p.searchQuery === undefined)
            p = p.parent;
        const words = String(p?.searchQuery ?? "").toLowerCase().split(/\s+/).filter(w => w);
        if (words.length === 0)
            return;
        // every word somewhere (the page's name counts), one of them in the row or the section
        const has = t => {
            const own = `${t} ${root.title}`.toLowerCase();
            const all = `${own} ${p.searchContext ?? ""}`.toLowerCase();
            return words.every(w => SearchWords.has(all, w)) && words.some(w => SearchWords.has(own, w));
        };
        if (has(""))
            return;
        // a row stays when it matches; a holder of rows stays when one of them does
        const keep = item => {
            if (item.isSettingRow)
                return item.label !== undefined && has(`${item.label} ${item.description ?? ""}`);
            if (!hasRow(item, 0))
                return false;
            let any = false;
            for (const c of Array.from(item.children))
                if (keep(c))
                    any = true;
                else
                    c.parent = putAside;
            return any;
        };
        let any = false;
        for (const c of Array.from(body.children))
            if (keep(c))
                any = true;
            else
                c.parent = putAside;
        searchHidden = !any;
    }
    spacing: Style.gapSm

    Item {
        width: parent.width
        height: 30

        IconLabel {
            x: Style.gapXs
            anchors.verticalCenter: parent.verticalCenter
            icon: root.icon
            iconSize: 20
            iconFill: 1
            text: root.title
            color: Colors.primary
            font.pixelSize: Style.textMd
            font.weight: Font.DemiBold
        }

        MButton {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            visible: root.changed
            text: "Reset section"
            icon: "undo"
            variant: "text"
            buttonHeight: 28
            onClicked: Config.resetMany(root.keys)
        }
    }

    Rectangle {
        width: parent.width
        height: body.implicitHeight + Style.gapSm * 2
        radius: Style.radiusLg
        color: Colors.card

        Column {
            id: body

            x: Style.gapMd
            y: Style.gapSm
            width: parent.width - Style.gapMd * 2
        }
    }
}
