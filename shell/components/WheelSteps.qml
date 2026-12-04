import QtQuick

// Turns wheel events into whole steps. A mouse wheel notch is 120; touchpads and high-resolution
// wheels send many small events for the same movement, and counting each as a step jumped the
// volume to 0 or skipped through tracks. Sideways scrolling isn't a step either way.
//   WheelSteps { id: steps }
//   onWheel: event => { const n = steps.take(event); ... }   // n > 0: up / away from you
QtObject {
    property real rest: 0

    function take(event: var): int {
        const dy = event?.angleDelta?.y ?? 0;
        if (dy === 0)
            return 0;
        if (rest !== 0 && Math.sign(rest) !== Math.sign(dy))
            rest = 0; // changed direction: start over
        rest += dy;
        const n = Math.trunc(rest / 120);
        rest -= n * 120;
        return n;
    }
}
