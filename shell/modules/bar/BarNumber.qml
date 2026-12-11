import QtQuick
import qs.components

// A number on the bar that changes (CPU %, memory, volume, the weather...). Every digit is one
// width, so 11% -> 12% keeps the pill's size, but it's only as wide as the number, like Noctalia's:
// keeping room for the widest value ("1%" in room for "88%") left an uneven gap beside the pill
// whenever the number was shorter, and centering it only split that gap in two.
MText {
    property bool vertical: false

    // down a side bar a value can take two lines (2h / 15m): each line centered
    horizontalAlignment: vertical ? Text.AlignHCenter : Text.AlignLeft
    font.features: ({
            "tnum": 1
        })
}
