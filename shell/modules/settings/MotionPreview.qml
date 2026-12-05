import QtQuick
import qs.config
import qs.theme
import qs.components

// The Motion page's little stage: the shell's own moves played with the current settings. A pill
// springs across like the workspace pill, a card grows out like a panel, a button squishes like a
// press. Tap it to play again; it also plays whenever Bounce or Speed changes.
Rectangle {
    id: root

    property bool flipped: false
    property bool pressed: false

    function play(): void {
        flipped = !flipped;
        pressed = true;
        release.restart();
    }

    height: 112
    radius: Style.radiusLg
    color: Colors.field

    // the pill (the workspace pill's move)
    Rectangle {
        id: track

        x: Style.gapLg
        anchors.verticalCenter: parent.verticalCenter
        width: Math.max(120, parent.width - card.width - press.width - Style.gapLg * 5)
        height: 36
        radius: height / 2
        color: Colors.alpha(Colors.surfaceContent, 0.06)

        Rectangle {
            width: 52
            height: 28
            radius: height / 2
            anchors.verticalCenter: parent.verticalCenter
            x: root.flipped ? parent.width - width - 4 : 4
            color: Colors.primary

            Behavior on x {
                Anim {
                    kind: "slow"
                }
            }
        }
    }

    // the card (a panel growing out)
    Rectangle {
        id: card

        anchors.right: press.left
        anchors.rightMargin: Style.gapLg
        anchors.verticalCenter: parent.verticalCenter
        width: 84
        height: 64
        radius: Style.radiusMd
        color: Colors.secondaryContainer
        transformOrigin: Item.Top
        scale: root.flipped ? 1 : 0.55
        opacity: root.flipped ? 1 : 0.5

        Column {
            anchors.centerIn: parent
            spacing: 6

            Repeater {
                model: 3

                Rectangle {
                    required property int index

                    width: [52, 40, 46][index]
                    height: 6
                    radius: 3
                    color: Colors.alpha(Colors.secondaryContainerContent, 0.5)
                }
            }
        }

        Behavior on scale {
            Anim {}
        }
        Behavior on opacity {
            Anim {
                kind: "effect"
            }
        }
    }

    // the button (a press)
    Rectangle {
        id: press

        anchors.right: parent.right
        anchors.rightMargin: Style.gapLg
        anchors.verticalCenter: parent.verticalCenter
        width: 48
        height: 48
        radius: root.pressed ? Style.radiusMd : height / 2
        color: Colors.tertiaryContainer
        scale: root.pressed ? 0.85 : 1

        Icon {
            anchors.centerIn: parent
            icon: "touch_app"
            size: 22
            color: Colors.tertiaryContainerContent
        }

        Behavior on scale {
            Anim {
                kind: "press"
            }
        }
        Behavior on radius {
            Anim {
                kind: "fast"
            }
        }
    }

    MText {
        x: Style.gapLg
        y: parent.height - height - Style.gapSm
        text: "Tap to play"
        color: Colors.surfaceVariantContent
        font.pixelSize: Style.textXs
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.play()
    }

    Timer {
        id: release

        interval: Math.max(120, Motion.duration("press"))
        onTriggered: root.pressed = false
    }

    // a new feel: show it
    Timer {
        id: replay

        interval: 200
        onTriggered: root.play()
    }
    Connections {
        target: Config.animation

        function onBounceChanged(): void {
            replay.restart();
        }
        function onSpeedChanged(): void {
            replay.restart();
        }
    }
}
