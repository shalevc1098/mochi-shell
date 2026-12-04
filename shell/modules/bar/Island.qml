pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.config
import qs.theme
import qs.components

// A rounded group of bar modules. In "islands" style it draws its own background and its
// width springs whenever a module grows or shrinks.
Item {
    id: root

    required property var bar
    required property var modules
    readonly property bool framed: bar.style === "islands"
    readonly property real pad: framed ? Config.bar.padding : 0

    // The width springs to fit the modules. Growing, the content is revealed through a rounded clip
    // as the island widens. Shrinking, the spring never dips below the content (it would clip the
    // last module for a moment). Every resize starts from the width on screen. The rounded clip
    // draws through a texture that gets resampled while it resizes, so it's only used while
    // revealing; otherwise nothing is clipped at all.
    readonly property real fit: row.implicitWidth + pad * 2
    property real animated: 0
    property real floor: 0 // the narrowest it may be right now: the content while shrinking
    property bool growing: false
    readonly property bool revealing: growing && widthAnim.running

    onFitChanged: {
        const now = Math.max(animated, floor);
        growing = fit > now;
        floor = growing ? 0 : fit;
        widthAnim.stop();
        animated = now;
        widthAnim.to = fit;
        widthAnim.start();
    }

    Anim {
        id: widthAnim

        target: root
        property: "animated"
        kind: "fast"
    }

    visible: modules.length > 0 && row.implicitWidth > 0
    height: parent.height
    width: Math.max(animated, floor)

    Shadow {
        target: bgRect
        visible: root.framed && Config.bar.shadow.enabled && root.width > 1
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

        x: root.pad
        width: Math.max(0, root.width - root.pad * 2)
        height: parent.height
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
        y: Math.round((box.height - row.height) / 2 * root.dpr) / root.dpr
        width: Math.ceil(row.width * root.dpr) / root.dpr
        height: row.height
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
        y: content.y
        width: content.width
        height: content.height

        Rectangle {
            y: -content.y
            width: box.width
            height: box.height
            radius: root.framed ? Math.max(0, root.bar.radiusFor(root.height) - root.pad) : 0
        }
    }

    ShaderEffectSource {
        id: revealMask

        sourceItem: revealShape
        hideSource: true
        visible: false
        live: root.revealing
    }

    Row {
        id: row

        parent: content
        spacing: Config.bar.spacing

        Repeater {
            model: root.modules

            Loader {
                required property string modelData
                readonly property string moduleName: modelData

                anchors.verticalCenter: parent.verticalCenter
                sourceComponent: root.bar.component(modelData)
                visible: item !== null && item.implicitWidth > 0
            }
        }
    }
}
