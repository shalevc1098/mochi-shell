import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.config
import qs.services
import qs.theme
import qs.components

// The launcher button. By default the mochi: a soft blob with two eyes that squishes when
// hovered. bar.launcherIcon swaps it for the distro's logo, a Material Symbols icon or an image
// file; the logo and the image are drawn in the theme color unless bar.launcherTint is off.
// Anything that can't be shown (no logo found, a missing file) falls back to the mochi.
Chip {
    id: root

    tip: "Apps"

    readonly property string kind: Config.bar.launcherIcon
    // the distro's logo icon, as /etc/os-release names it (LOGO=nix-snowflake)
    property string distroLogo: ""
    readonly property string imageSource: {
        if (kind === "distro")
            return distroLogo ? Icons.url(distroLogo, "") : "";
        if (kind === "image" && Config.bar.launcherImage)
            return `file://${Colors.expand(Config.bar.launcherImage)}`;
        return "";
    }
    readonly property bool showImage: imageSource !== "" && logo.status !== Image.Error
    readonly property bool showSymbol: kind === "symbol" && Config.bar.launcherSymbol !== ""
    readonly property bool showMochi: !showImage && !showSymbol
    // icons and logos hop up a little when hovered (scaling them would blur them)
    readonly property real hop: hovered && !pressed ? -2 : 0

    // Everything here comes to rest on whole physical pixels (centered in the 24px box at 1.5x
    // scaling it sat on half pixels: soft edged, and a pixel off depending on how it was drawn).
    // Only the resting spots are snapped and the motion between them glides; snapping every
    // frame of it made the eyes jitter.
    readonly property real dpr: Window.window?.devicePixelRatio ?? 1
    function snap(v: real): real {
        return Math.round(v * dpr) / dpr;
    }

    padding: bar.padFor(widgetId, Config.bar.modulePadding, 0)
    active: Ui.isOpen("launcher", bar.screen?.name)
    onClicked: bar.toggle("launcher", root)

    FileView {
        path: root.kind === "distro" ? "/etc/os-release" : ""
        printErrors: false
        onLoaded: {
            const t = text();
            const logoName = t.match(/^LOGO="?([^"\n]+)"?/m)?.[1];
            const id = t.match(/^ID="?([^"\n]+)"?/m)?.[1];
            root.distroLogo = logoName || (id ? `distributor-logo-${id}` : "");
        }
    }

    Item {
        width: root.vertical ? parent.width : 24
        height: root.vertical ? 24 : root.bar.chipHeight

        Rectangle {
            id: blob

            // the size it's heading to: positions come from this, not from the size mid-squish
            readonly property real w: root.hovered ? 25 : 22
            readonly property real h: root.hovered ? 15 : 18

            visible: root.showMochi
            x: root.snap((parent.width - w) / 2)
            y: root.snap((parent.height - h) / 2 + (root.hovered ? 1 : 0)) // sinks as it squishes
            width: w
            height: h
            radius: Math.min(width, height) / 2
            color: Colors.primary

            Behavior on x {
                Anim {
                    kind: "fast"
                }
            }
            Behavior on y {
                Anim {
                    kind: "fast"
                }
            }
            Behavior on width {
                Anim {
                    kind: "fast"
                }
            }
            Behavior on height {
                Anim {
                    kind: "fast"
                }
            }

            Row {
                x: root.snap((blob.w - width) / 2)
                y: root.snap((blob.h - height) / 2 - 1)
                height: 4
                spacing: 6

                Behavior on x {
                    Anim {
                        kind: "fast"
                    }
                }
                Behavior on y {
                    Anim {
                        kind: "fast"
                    }
                }

                Repeater {
                    model: 2

                    // blinks shut toward its middle when pressed
                    Rectangle {
                        y: (4 - height) / 2
                        width: 3
                        height: root.pressed ? 1.5 : 4
                        radius: 1.5
                        color: Colors.primaryContent

                        Behavior on height {
                            Anim {
                                kind: "fast"
                            }
                        }
                    }
                }
            }
        }

        Icon {
            visible: root.showSymbol
            x: root.snap((parent.width - width) / 2)
            y: root.snap((parent.height - height) / 2 + root.hop)
            icon: Config.bar.launcherSymbol
            size: 22
            fill: 1
            color: Colors.primary

            Behavior on y {
                Anim {
                    kind: "fast"
                }
            }
        }

        // the logo or image: as is, or as a flat theme-color silhouette (its shape masks a
        // rectangle of the color; tinting it instead kept its own light and dark parts, so a
        // two-tone logo came out dull)
        Item {
            visible: root.showImage
            x: root.snap((parent.width - width) / 2)
            y: root.snap((parent.height - height) / 2 + root.hop)
            width: 22
            height: 22

            Behavior on y {
                Anim {
                    kind: "fast"
                }
            }

            Image {
                id: logo

                anchors.fill: parent
                source: root.imageSource
                sourceSize: Qt.size(66, 66)
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
                asynchronous: true
            }

            // the logo as a live texture for the mask (hiding the logo itself while tinted); a
            // hidden logo with its own layer never redrew once its picture changed, which left
            // the mask empty and showed a plain square
            ShaderEffectSource {
                id: logoMask

                anchors.fill: parent
                sourceItem: logo
                hideSource: Config.bar.launcherTint
                visible: false
            }

            Rectangle {
                anchors.fill: parent
                visible: Config.bar.launcherTint
                color: Colors.primary
                layer.enabled: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: logoMask
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1
                }
            }
        }
    }
}
