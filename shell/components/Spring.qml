import QtQuick

// A Behavior that moves like `Anim` but never swings more than `animation.overshoot` px past where
// it stops: a long move gets a smaller bounce of the same shape instead of a bigger, faster one.
// Use it for anything whose moves vary in length (positions, sizes, scrolling, a slider's fill);
// a value that isn't in px gives its px per unit as `unit` (a 0..1 ratio: the track's length). A
// turn counts its degrees as px: a chevron flipping 180° swung 32° past before, now 12° at most.
Behavior {
    id: root

    property string kind: "spatial"
    property real unit: 1

    // runs before the animation starts, while the property still holds where it starts from
    onTargetValueChanged: anim.distance = Math.abs(Number(targetValue) - Number(targetProperty.object?.[targetProperty.name])) * Math.abs(unit)

    Anim {
        id: anim

        kind: root.kind
    }
}
