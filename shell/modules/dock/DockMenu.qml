pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.theme
import qs.components

// A dock icon's right-click menu: open another window, the app's own actions ("New private
// window"), close its windows, pin / unpin. Right-click used to unpin at once, with no way back
// from a slip. A popup above the icon: clicking anywhere else or Escape closes it.
PopupWindow {
    id: root

    property Item target: null // the icon's delegate (it has `running` and `launching`)
    property var app: null // the dock entry: { id, entry, windows, pinned }
    property int current: -1 // highlighted row (keyboard)
    property real widest: 0 // the widest row's icon + label
    readonly property real margin: 18 // room for the shadow
    readonly property real pad: Style.gapSm

    readonly property var items: {
        const a = app;
        if (!a)
            return [];
        const out = [];
        if (a.entry)
            out.push({
                icon: "open_in_new",
                label: a.windows.length > 0 ? "New window" : "Open",
                run: () => {
                    Apps.launch(a.entry);
                    if (root.target && !root.target.running)
                        root.target.launching = true;
                }
            });
        for (const act of (a.entry?.actions ?? []).slice(0, 4))
            out.push({
                appIcon: act.icon || a.entry.icon,
                label: act.name,
                run: () => Apps.launchAction(a.entry, act)
            });
        if (a.windows.length > 0)
            out.push({
                icon: "close",
                label: a.windows.length > 1 ? `Close ${a.windows.length} windows` : "Close window",
                divider: true,
                run: () => {
                    for (const w of a.windows)
                        Hypr.closeWindow(w);
                }
            });
        out.push({
            icon: a.pinned ? "keep_off" : "keep",
            label: a.pinned ? "Unpin from dock" : "Pin to dock",
            divider: a.windows.length === 0,
            run: () => root.togglePin(a)
        });
        return out;
    }

    function openFor(item: Item, a: var): void {
        visible = false;
        widest = 0;
        target = item;
        app = a;
        current = -1;
        visible = true;
        keys.forceActiveFocus();
    }

    function runItem(i: int): void {
        const it = items[i];
        visible = false;
        it?.run();
    }

    // a pin may be written as a short name ("dolphin" for org.kde.dolphin): unpin whatever
    // resolves to this app
    function togglePin(a: var): void {
        const resolves = p => p === a.id || (DesktopEntries.byId(p) ?? DesktopEntries.heuristicLookup(p))?.id === a.id;
        const pins = Config.dock.pinned.slice();
        Config.dock.pinned = a.pinned ? pins.filter(p => !resolves(p)) : [...pins, a.id];
    }

    anchor.item: target
    anchor.rect.x: target ? target.width / 2 : 0
    anchor.rect.y: margin - 6
    anchor.rect.width: 1
    anchor.rect.height: 1
    anchor.edges: Edges.Top
    anchor.gravity: Edges.Top
    grabFocus: true
    implicitWidth: card.width + margin * 2
    implicitHeight: card.height + margin * 2
    color: "transparent"
    visible: false

    Shadow {
        target: card
        visible: Config.appearance.shadows
        radius: card.radius
        blur: 16
        offsetY: 3
        strength: 0.3
        scale: card.scale
    }

    Rectangle {
        id: card

        x: root.margin
        y: root.margin
        width: Math.max(200, root.widest + Style.gapSm + 2 + Style.gapLg + root.pad * 2)
        height: column.implicitHeight + root.pad * 2
        radius: Style.radiusLg
        color: Colors.alpha(Colors.panel, Config.appearance.panelOpacity)
        border.width: Colors.lineWidth
        border.color: Colors.alpha(Colors.line, Config.appearance.panelOpacity)
        transformOrigin: Item.Bottom
        opacity: root.visible ? 1 : 0
        scale: root.visible ? 1 : 0.92

        Behavior on opacity {
            Anim {
                kind: "effectFast"
            }
        }
        Behavior on scale {
            Anim {
                kind: "fast"
            }
        }

        Item {
            id: keys

            focus: true
            Keys.onPressed: event => {
                const n = root.items.length;
                if (event.key === Qt.Key_Escape)
                    root.visible = false;
                else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab)
                    root.current = (root.current + 1) % n;
                else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab)
                    root.current = (root.current - 1 + n) % n;
                else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) && root.current >= 0)
                    root.runItem(root.current);
                else
                    return;
                event.accepted = true;
            }
        }

        Column {
            id: column

            x: root.pad
            y: root.pad

            Repeater {
                model: root.items

                Column {
                    id: row

                    required property var modelData
                    required property int index

                    // a line above the window / pin rows, apart from opening things
                    Item {
                        visible: row.modelData.divider === true && row.index > 0
                        width: card.width - root.pad * 2
                        height: 9

                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.width - Style.gapMd * 2
                            height: 1
                            color: Colors.outlineVariant
                        }
                    }

                    Rectangle {
                        width: card.width - root.pad * 2
                        height: 38
                        radius: Style.radiusSm
                        color: root.current === row.index ? Colors.alpha(Colors.surfaceContent, 0.08) : "transparent"

                        StateLayer {
                            id: hit

                            onPositionChanged: mouse => {
                                if (Ui.pointerMoved(hit, mouse.x, mouse.y))
                                    root.current = row.index;
                            }
                            onClicked: root.runItem(row.index)
                        }

                        Row {
                            x: Style.gapSm + 2
                            onImplicitWidthChanged: root.widest = Math.max(root.widest, implicitWidth)
                            Component.onCompleted: root.widest = Math.max(root.widest, implicitWidth)
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: Style.iconGap

                            Item {
                                width: 20
                                height: 20
                                anchors.verticalCenter: parent.verticalCenter

                                Icon {
                                    visible: !row.modelData.appIcon
                                    anchors.centerIn: parent
                                    icon: row.modelData.icon ?? ""
                                    size: 19
                                    color: Colors.surfaceVariantContent
                                }

                                AppIcon {
                                    visible: !!row.modelData.appIcon
                                    anchors.centerIn: parent
                                    implicitSize: 18
                                    name: row.modelData.appIcon ?? ""
                                    fallback: ""
                                }
                            }

                            MText {
                                anchors.verticalCenter: parent.verticalCenter
                                text: row.modelData.label
                            }
                        }
                    }
                }
            }
        }
    }
}
