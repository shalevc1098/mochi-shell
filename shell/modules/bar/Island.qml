pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.config
import qs.services
import qs.theme
import qs.components

// A rounded group of bar modules. In "islands" style it draws its own background and its
// width springs whenever a module grows or shrinks. With separate pills (bar.pills) every module,
// or group of modules, gets a pill of its own instead: on an islands bar a small island each, on
// the others a pill on the bar.
Item {
    id: root

    required property var bar
    required property var modules
    readonly property bool pills: Config.bar.pills
    readonly property bool pillIslands: pills && bar.style === "islands"
    readonly property bool framed: bar.style === "islands" && !pills
    // the modules, a pill's worth at a time: with separate pills, neighbours in the same group
    // (bar.widgets.<id>.group) share one; else each is alone, which draws the same as one row.
    // Kept as text so it only changes when the grouping does: a new list remakes every module,
    // and bar.widgets changes with any widget's option (a clock's format...).
    readonly property string groupKey: {
        const out = [];
        let last = "";
        for (const id of modules) {
            const g = pills ? String(Config.bar.widgets?.[id]?.group ?? "") : "";
            if (g !== "" && g === last)
                out[out.length - 1].push(id);
            else
                out.push([id]);
            last = g;
        }
        return JSON.stringify(out);
    }
    readonly property var groups: JSON.parse(groupKey)
    readonly property real pad: framed ? Config.bar.padding : 0
    // on a bar down the side of the screen the modules go in a column and the island's height
    // springs instead of its width
    readonly property bool vertical: bar.vertical

    // The width springs to fit the modules. Growing, the content is revealed through a rounded clip
    // as the island widens. Shrinking, the spring never dips below the content (it would clip the
    // last module for a moment). Every resize starts from the width on screen. The rounded clip
    // draws through a texture that gets resampled while it resizes, so it's only used while
    // revealing; otherwise nothing is clipped at all.
    readonly property real contentLength: vertical ? row.implicitHeight : row.implicitWidth
    readonly property real fit: contentLength + pad * 2
    readonly property bool hasContent: modules.length > 0 && contentLength > 0
    // the most room it may take along the bar (the bar gives it what the others leave); past
    // it, the modules scroll, with arrows at its ends
    property real maxLength: Infinity
    readonly property bool overflowing: fit > maxLength + 0.5
    readonly property real arrow: overflowing ? 22 : 0
    readonly property real target: Math.min(fit, maxLength)
    property real animated: 0
    property real floor: 0 // the narrowest it may be right now: the content while shrinking
    property bool growing: false
    readonly property bool revealing: growing && widthAnim.running

    onTargetChanged: resize()

    // at startup it waits for the windows opening beside the bar, to grow in smoothly
    Connections {
        target: Ui

        function onGrowChanged(): void {
            root.resize();
        }
    }

    function resize(): void {
        if (!Ui.grow)
            return;
        const now = Math.max(animated, floor);
        growing = target > now;
        floor = growing ? 0 : target;
        widthAnim.stop();
        animated = now;
        widthAnim.to = target;
        widthAnim.distance = Math.abs(target - now);
        widthAnim.start();
    }

    // how far the modules are scrolled (while they don't all fit)
    property real scroll: 0
    readonly property real maxScroll: Math.max(0, contentLength - (vertical ? box.height : box.width))
    onMaxScrollChanged: if (scroll > maxScroll)
        scroll = maxScroll
    function scrollBy(d: real): void {
        scroll = Math.max(0, Math.min(maxScroll, scroll + d));
    }

    Spring on scroll {
        kind: "fast"
    }

    Anim {
        id: widthAnim

        target: root
        property: "animated"
        kind: "fast"
    }

    visible: hasContent && maxLength >= 1
    opacity: Ui.grow ? 1 : 0
    height: vertical ? Math.max(animated, floor) : parent.height
    width: vertical ? parent.width : Math.max(animated, floor)

    Shadow {
        target: bgRect
        visible: root.framed && Config.bar.shadow.enabled && root.width > 1 && root.bar.background.a > 0
        radius: bgRect.radius
        blur: Config.bar.shadow.blur
        spread: Config.bar.shadow.spread
        offsetY: Config.bar.shadow.offsetY
        strength: Config.bar.shadow.opacity
        cutout: root.bar.background.a < 0.999
    }

    Rectangle {
        id: bgRect

        visible: root.framed
        anchors.fill: parent
        radius: root.bar.radiusFor(height)
        color: root.bar.background
        border.width: Config.bar.border.width
        border.color: root.bar.borderColor
    }

    readonly property real dpr: Window.window?.devicePixelRatio ?? 1

    Item {
        id: box

        x: root.vertical ? 0 : root.pad + root.arrow
        y: root.vertical ? root.pad + root.arrow : 0
        width: root.vertical ? parent.width : Math.max(0, root.width - (root.pad + root.arrow) * 2)
        height: root.vertical ? Math.max(0, root.height - (root.pad + root.arrow) * 2) : parent.height
        // only while the modules don't all fit (they scroll inside it then)
        clip: root.overflowing
    }

    // While revealing, the modules are cut to the island's rounded shape as it springs wider, so
    // ones that appear or grow show up with it instead of spilling past its edge (and a pill
    // touching the end stays round). It's a mask on the modules where they are: moving them
    // into a clipping item reset their hover, so a hovered chip flickered every time the island
    // resized, which a changing window title does constantly. The masked layer is whole
    // physical pixels wide, so the modules aren't resampled meanwhile.
    Item {
        id: content

        parent: box
        x: root.vertical ? Math.round((box.width - row.width) / 2 * root.dpr) / root.dpr : -root.scroll
        y: root.vertical ? -root.scroll : Math.round((box.height - row.height) / 2 * root.dpr) / root.dpr
        width: Math.ceil(row.width * root.dpr) / root.dpr
        height: root.vertical ? Math.ceil(row.height * root.dpr) / root.dpr : row.height
        layer.enabled: root.revealing
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: revealMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
        }
    }

    // the island's inner shape in the modules' coordinates, as a texture for the mask
    Item {
        id: revealShape

        parent: box
        x: content.x
        y: content.y
        width: content.width
        height: content.height

        Rectangle {
            x: -content.x
            y: -content.y
            width: box.width
            height: box.height
            radius: root.framed ? Math.max(0, root.bar.radiusFor(root.height) - root.pad) : 0
        }
    }

    // when the modules don't all fit: arrows at the ends scroll them (dim at the end of the way)
    Repeater {
        model: root.overflowing ? [-1, 1] : []

        Item {
            id: arrowButton

            required property int modelData
            readonly property bool can: modelData < 0 ? root.scroll > 0.5 : root.scroll < root.maxScroll - 0.5

            x: root.vertical ? 0 : modelData < 0 ? root.pad : root.width - root.pad - root.arrow
            y: root.vertical ? (modelData < 0 ? root.pad : root.height - root.pad - root.arrow) : 0
            width: root.vertical ? root.width : root.arrow
            height: root.vertical ? root.arrow : root.height

            Icon {
                anchors.centerIn: parent
                icon: root.vertical ? (arrowButton.modelData < 0 ? "keyboard_arrow_up" : "keyboard_arrow_down") : (arrowButton.modelData < 0 ? "chevron_left" : "chevron_right")
                size: 18
                color: Colors.surfaceVariantContent
                opacity: arrowButton.can ? 1 : 0.35
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: arrowButton.can ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: root.scrollBy(arrowButton.modelData * Math.max(40, (root.vertical ? box.height : box.width) * 0.6))
            }

            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: event => root.scrollBy(event.angleDelta.y > 0 ? -60 : 60)
            }
        }
    }

    ShaderEffectSource {
        id: revealMask

        sourceItem: revealShape
        hideSource: true
        visible: false
        live: root.revealing
    }

    // a row, or a column on a side bar; modules centered across it
    Grid {
        id: row

        parent: content
        // one column down a side bar, else one long row (only the column count changes:
        // switching rows and columns together passed through a 1 x 1 grid). A row has exactly
        // as many columns as it shows: with more, Qt's Grid puts one more gap after the last
        // (every island was a gap longer at its end, and a lone module sat off center in its pill).
        columns: root.vertical ? 1 : Math.max(1, shown)
        readonly property int shown: {
            let n = 0;
            for (let i = 0; i < pillsRep.count; i++)
                if (pillsRep.itemAt(i)?.shown)
                    n++;
            return n;
        }
        spacing: root.pills ? Config.bar.pillGap : Config.bar.spacing
        verticalItemAlignment: Grid.AlignVCenter
        horizontalItemAlignment: Grid.AlignHCenter

        Repeater {
            id: pillsRep

            model: root.groups

            // a pill's worth of modules: one module, or a group (bar.widgets.<id>.group) when
            // each pill is separate; spacers and separators on their own get no pill
            Item {
                id: slot

                required property var modelData
                readonly property bool pilled: root.pills && !(modelData.length === 1 && ["spacer", "separator"].includes(modelData[0].split("#")[0]))
                // room inside the pill around its modules, along the bar (an island's padding)
                readonly property real inset: pilled ? Config.bar.padding : 0
                // on an islands bar a pill is a small island, as thick as the islands are
                readonly property real thickness: pilled && root.pillIslands ? (root.vertical ? root.width : root.height) : (root.vertical ? mods.width : mods.height)
                // never shorter than it's thick: a short label ("US") made an egg, not a circle
                readonly property real length: Math.max((root.vertical ? mods.height : mods.width) + inset * 2, pilled ? thickness : 0)

                // (the modules' own sizes, never their `visible`: that reads false while this is
                // hidden, so it could never show again)
                readonly property bool shown: mods.implicitWidth > 0 && mods.implicitHeight > 0
                visible: shown
                width: root.vertical ? thickness : length
                height: root.vertical ? length : thickness

                Shadow {
                    target: pill
                    visible: slot.pilled && root.pillIslands && Config.bar.shadow.enabled && pill.color.a > 0
                    radius: pill.radius
                    blur: Config.bar.shadow.blur
                    spread: Config.bar.shadow.spread
                    offsetY: Config.bar.shadow.offsetY
                    strength: Config.bar.shadow.opacity
                    cutout: pill.color.a < 0.999
                }

                Rectangle {
                    id: pill

                    visible: slot.pilled
                    anchors.fill: parent
                    radius: root.bar.radiusFor(Math.min(width, height))
                    color: root.bar.pillBackground
                    border.width: root.pillIslands ? Config.bar.border.width : 0
                    border.color: root.bar.borderColor
                }

                Grid {
                    id: mods

                    x: Math.round((slot.width - width) / 2 * root.dpr) / root.dpr
                    y: Math.round((slot.height - height) / 2 * root.dpr) / root.dpr
                    // as many columns as it shows (see the row above)
                    columns: root.vertical ? 1 : Math.max(1, shown)
                    readonly property int shown: {
                        let n = 0;
                        for (let i = 0; i < modsRep.count; i++)
                            if (modsRep.itemAt(i)?.shown)
                                n++;
                        return n;
                    }
                    spacing: Config.bar.spacing
                    verticalItemAlignment: Grid.AlignVCenter
                    horizontalItemAlignment: Grid.AlignHCenter

                    Repeater {
                        id: modsRep

                        model: slot.modelData

                        Loader {
                            required property string modelData
                            // "clock#2" is a second clock: the module is the part before the #,
                            // the whole thing is this one's id (its own settings in bar.widgets)
                            readonly property string moduleName: modelData.split("#")[0]

                            readonly property bool shown: item !== null && item.implicitWidth > 0 && item.implicitHeight > 0

                            sourceComponent: root.bar.component(moduleName)
                            visible: shown
                            onLoaded: if (item && "widgetId" in item)
                                item.widgetId = modelData
                        }
                    }
                }
            }
        }
    }
}
