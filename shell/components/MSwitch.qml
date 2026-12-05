import QtQuick
import qs.theme

// Material 3 switch. The thumb grows when on, swells while pressed and bounces across.
Item {
    id: root

    property bool checked: false

    signal toggled

    implicitWidth: 52
    implicitHeight: 32

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Colors.primary : Colors.crisp ? Colors.track : Colors.field
        border.width: root.checked ? 0 : 2
        border.color: Colors.outline

        Behavior on color {
            CAnim {}
        }
    }

    Rectangle {
        id: thumb

        property real size: area.pressed ? 28 : root.checked ? 24 : 16
        // animated apart from the size: with the Behavior on x (which follows the size too),
        // every frame of the press swell restarted the slide from a standstill, so the thumb sat
        // still until the swell was done
        property real center: root.checked ? root.width - root.height / 2 : root.height / 2

        x: center - size / 2
        y: (root.height - size) / 2
        width: size
        height: size
        radius: size / 2
        color: root.checked ? Colors.primaryContent : Colors.crisp ? Colors.surfaceContent : Colors.outline

        Icon {
            anchors.centerIn: parent
            icon: "check"
            size: 16
            weight: 600
            color: Colors.primary
            opacity: root.checked ? 1 : 0
            scale: root.checked ? 1 : 0.4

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
        }

        Behavior on center {
            Anim {
                kind: "fast"
            }
        }
        Behavior on size {
            Anim {
                kind: "fast"
            }
        }
        Behavior on color {
            CAnim {}
        }
    }

    MouseArea {
        id: area

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
