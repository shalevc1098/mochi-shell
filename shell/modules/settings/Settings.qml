pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.config
import qs.services
import qs.theme
import qs.components
import qs.modules.snip

// Live settings with a navigation rail. Every change applies instantly and is saved to
// ~/.config/mochi-shell/config.json (which can also be edited by hand; it hot-reloads).
Popout {
    id: root

    readonly property real pad: Style.gapLg
    readonly property var seeds: ["#a47f42", "#c2185b", "#7b5ea7", "#3f6fd8", "#00897b", "#5f8f3a", "#e0703a", "#8d6e63"]
    readonly property var pages: [
        {
            id: "look",
            label: "Look",
            icon: "palette"
        },
        {
            id: "motion",
            label: "Motion",
            icon: "animation"
        },
        {
            id: "bar",
            label: "Bar",
            icon: "toolbar"
        },
        {
            id: "layout",
            label: "Layout",
            icon: "dashboard_customize"
        },
        {
            id: "alerts",
            label: "Alerts",
            icon: "notifications"
        },
        {
            id: "system",
            label: "System",
            icon: "tune"
        },
        {
            id: "displays",
            label: "Displays",
            icon: "monitor"
        }
    ]
    property int page: 0
    property bool confirmReset: false

    // every config path the current page edits (rows mark themselves with isSettingRow)
    function pageKeys(item: var): var {
        if (!item)
            return [];
        let out = item.isSettingRow ? item.keys.slice() : [];
        for (const c of item.children ?? [])
            out = out.concat(pageKeys(c));
        return out;
    }
    readonly property var currentKeys: pageKeys(pageLoader.item)
    readonly property bool pageChanged: currentKeys.length > 0 && Config.anyChanged(currentKeys)

    Timer {
        id: confirmTimer

        interval: 4000
        onTriggered: root.confirmReset = false
    }

    name: "settings"
    align: "middle"
    // always start on the first page, unless a page was asked for (mochi ipc call settings open bar)
    onOpened: {
        page = Math.max(0, pages.findIndex(p => p.id === Ui.settingsPage));
        Ui.settingsPage = "";
        flick.contentY = 0; // the same page as last time isn't reloaded, so its scroll would stay
    }

    // asked for a page while already open: go there
    Connections {
        target: Ui

        function onSettingsPageChanged(): void {
            const i = root.pages.findIndex(p => p.id === Ui.settingsPage);
            if (root.open && i >= 0) {
                root.page = i;
                Ui.settingsPage = "";
            }
        }
    }
    scrim: true
    contentWidth: 720
    contentHeight: 780

    // navigation rail
    Item {
        id: rail

        width: 92
        height: parent.height

        Rectangle {
            id: pill

            x: (rail.width - width) / 2
            y: railColumn.y + root.page * 72 + 6
            width: 56
            height: 32
            radius: 16
            color: Colors.selected

            Behavior on y {
                enabled: root.ready // back to the first page on open: jump, don't slide

                Anim {
                    kind: "fast"
                }
            }
        }

        Column {
            id: railColumn

            y: root.pad + 8

            Repeater {
                model: root.pages

                Item {
                    id: tab

                    required property var modelData
                    required property int index
                    readonly property bool current: root.page === index

                    width: rail.width
                    height: 72

                    Icon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 6 + (32 - height) / 2
                        icon: tab.modelData.icon
                        size: 22
                        fill: tab.current ? 1 : 0
                        color: tab.current ? Colors.selectedContent : Colors.surfaceVariantContent
                        scale: hit.pressed ? 0.8 : 1

                        Behavior on scale {
                            Anim {
                                kind: "press"
                            }
                        }
                    }

                    MText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 42
                        text: tab.modelData.label
                        font.pixelSize: Style.textXs
                        font.weight: tab.current ? Font.DemiBold : Font.Medium
                        color: tab.current ? Colors.surfaceContent : Colors.surfaceVariantContent
                    }

                    MouseArea {
                        id: hit

                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.page = tab.index
                    }
                }
            }
        }
    }

    Item {
        id: header

        anchors.left: rail.right
        y: root.pad
        width: parent.width - rail.width - root.pad
        height: 44

        MText {
            anchors.verticalCenter: parent.verticalCenter
            text: root.pages[root.page].label
            font.pixelSize: Style.textXl
            font.weight: Font.DemiBold
        }

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: Style.gapXs

            MButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: Config.undoValues !== null
                text: "Undo reset"
                icon: "redo"
                variant: "tonal"
                onClicked: Config.undoReset()
            }

            MButton {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.pageChanged && Config.undoValues === null
                text: "Reset page"
                icon: "undo"
                variant: "text"
                onClicked: Config.resetMany(root.currentKeys)
            }

            MButton {
                anchors.verticalCenter: parent.verticalCenter
                text: "Edit file"
                icon: "edit_document"
                variant: "text"
                onClicked: {
                    Quickshell.execDetached(["xdg-open", Config.path]);
                    Ui.close();
                }
            }

            IconButton {
                anchors.verticalCenter: parent.verticalCenter
                icon: "close"
                variant: "tonal"
                onClicked: Ui.close()
            }
        }
    }

    Flickable {
        id: flick

        anchors.top: header.bottom
        anchors.topMargin: Style.gapMd
        anchors.bottom: parent.bottom
        anchors.left: rail.right
        width: parent.width - rail.width - root.pad
        contentHeight: (pageLoader.item?.implicitHeight ?? 0) + root.pad
        clip: true
        boundsBehavior: Flickable.DragOverBounds

        Loader {
            id: pageLoader

            width: flick.width
            sourceComponent: [lookPage, motionPage, barPage, layoutPage, alertsPage, systemPage, displaysPage][root.page]

            onLoaded: {
                flick.contentY = 0;
                if (root.ready) {
                    enter.restart();
                } else { // opening (back on the first page): the panel's own growing is enough
                    enter.stop();
                    pageLoader.y = 0;
                    pageLoader.opacity = 1;
                }
            }

            // each page hops in from below (switching pages)
            ParallelAnimation {
                id: enter

                Anim {
                    target: pageLoader
                    property: "y"
                    from: 24
                    to: 0
                    kind: "fast"
                }
                Anim {
                    target: pageLoader
                    property: "opacity"
                    from: 0
                    to: 1
                    kind: "effect"
                }
            }
        }
    }

    Component {
        id: displaysPage

        DisplaysPage {}
    }

    Component {
        id: lookPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "You"
                icon: "account_circle"

                SettingRow {
                    label: "Avatar"
                    description: "Path to your picture"
                    keys: ["appearance.avatar"]
                    wide: true

                    Row {
                        width: parent.width
                        spacing: Style.gapMd

                        Avatar {
                            size: 40
                        }

                        TextSetting {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width - 40 - Style.gapMd
                            value: Config.appearance.avatar
                            placeholder: "~/.face"
                            onCommitted: v => Config.appearance.avatar = v
                        }
                    }
                }
            }

            Section {
                width: parent.width
                title: "Colors"
                icon: "palette"

                SettingRow {
                    label: "Color style"
                    description: "Crisp: neutral surfaces, solid accents, outlines. Tonal: Material 3 tinted containers."
                    keys: ["theme.palette"]

                    Choice {
                        value: Config.theme.palette
                        options: [
                            {
                                value: "crisp",
                                label: "Crisp"
                            },
                            {
                                value: "tonal",
                                label: "Tonal"
                            }
                        ]
                        onPicked: v => Config.theme.palette = v
                    }
                }

                SettingRow {
                    label: "Dark theme"
                    keys: ["theme.mode"]

                    MSwitch {
                        checked: Colors.dark
                        onToggled: Config.theme.mode = Colors.dark ? "light" : "dark"
                    }
                }

                SettingRow {
                    label: "Apps follow dark / light"
                    description: "Command run on every switch; {mode} becomes dark or light"
                    keys: ["theme.modeCommand"]
                    wide: true

                    TextSetting {
                        value: Config.theme.modeCommand
                        onCommitted: v => Config.theme.modeCommand = v
                    }
                }

                SettingRow {
                    label: "Follow dark / light from a file"
                    description: "A file holding dark or light, written by your own theme script. Empty = off."
                    keys: ["theme.modeFile"]
                    wide: true

                    TextSetting {
                        value: Config.theme.modeFile
                        placeholder: "~/.local/state/theme-mode.txt"
                        onCommitted: v => Config.theme.modeFile = v
                    }
                }

                SettingRow {
                    label: "Color source"
                    keys: ["theme.source"]
                    // ~ for home, like the other paths on this page
                    description: Config.theme.source === "wallpaper" ? (Colors.wallpaper.replace(new RegExp(`^${Quickshell.env("HOME")}(?=/)`), "~") || "No wallpaper found") : "Pick a seed color below"

                    Choice {
                        value: Config.theme.source
                        options: [
                            {
                                value: "wallpaper",
                                label: "Wallpaper"
                            },
                            {
                                value: "color",
                                label: "Color"
                            }
                        ]
                        onPicked: v => Config.theme.source = v
                    }
                }

                SettingRow {
                    visible: Config.theme.source === "color"
                    label: "Seed color"
                    keys: ["theme.seedColor"]

                    Row {
                        spacing: Style.gapXs

                        Repeater {
                            model: root.seeds

                            Rectangle {
                                id: swatch

                                required property string modelData
                                readonly property bool chosen: Config.theme.seedColor.toLowerCase() === modelData

                                width: 28
                                height: 28
                                radius: chosen ? Style.radiusXs * 1.4 : 14
                                color: modelData
                                border.width: chosen ? 2 : 0
                                border.color: Colors.surfaceContent
                                scale: swatchHit.pressed ? 0.8 : 1

                                MouseArea {
                                    id: swatchHit

                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Config.theme.seedColor = swatch.modelData
                                }

                                Behavior on radius {
                                    Anim {
                                        kind: "fast"
                                    }
                                }
                                Behavior on scale {
                                    Anim {
                                        kind: "press"
                                    }
                                }
                            }
                        }
                    }
                }

                SettingRow {
                    label: "Palette style"
                    keys: ["theme.scheme"]
                    wide: true

                    Flow {
                        width: parent.width
                        spacing: Style.gapXs

                        Repeater {
                            model: [["scheme-tonal-spot", "Tonal"], ["scheme-content", "Content"], ["scheme-expressive", "Expressive"], ["scheme-vibrant", "Vibrant"], ["scheme-fidelity", "Fidelity"], ["scheme-rainbow", "Rainbow"], ["scheme-fruit-salad", "Fruit salad"], ["scheme-neutral", "Neutral"], ["scheme-monochrome", "Mono"]]

                            MButton {
                                required property var modelData

                                text: modelData[1]
                                variant: Config.theme.scheme === modelData[0] ? "filled" : "outlined"
                                buttonHeight: 32
                                onClicked: Config.theme.scheme = modelData[0]
                            }
                        }
                    }
                }

                SettingRow {
                    label: "Contrast"
                    keys: ["theme.contrast"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.theme.contrast
                        from: -1
                        to: 1
                        step: 0.01
                        decimals: 2
                        onMoved: v => Config.theme.contrast = v
                    }
                }
            }

            Section {
                width: parent.width
                title: "Desktop widgets"
                icon: "widgets"

                SettingRow {
                    label: "Desktop widgets"
                    description: "Clocks, weather, calendar and more on the wallpaper, under your windows"
                    keys: ["desktop.enabled"]

                    MSwitch {
                        checked: Config.desktop.enabled
                        onToggled: Config.desktop.enabled = !Config.desktop.enabled
                    }
                }

                SettingRow {
                    visible: Config.desktop.enabled
                    label: "Arrange on the desktop"
                    description: "Widgets float above your windows: drag to move, scroll to resize"

                    MButton {
                        text: "Arrange"
                        icon: "drag_pan"
                        variant: "filled"
                        onClicked: {
                            Ui.close();
                            Desktop.editing = true;
                        }
                    }
                }

                SettingRow {
                    visible: Config.desktop.enabled
                    label: "Widgets"
                    keys: ["desktop.widgets"]
                    wide: true

                    DesktopWidgetList {}
                }

                SettingRow {
                    visible: Config.desktop.enabled
                    label: "Snap to a grid of"
                    keys: ["desktop.grid"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.desktop.grid
                        from: 1
                        to: 64
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.desktop.grid = Math.round(v)
                    }
                }
            }

            Section {
                width: parent.width
                title: "Shape & size"
                icon: "rounded_corner"

                SettingRow {
                    label: "Roundness"
                    keys: ["appearance.rounding"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.appearance.rounding
                        from: 0
                        to: 1.6
                        step: 0.01
                        decimals: 2
                        suffix: "×"
                        onMoved: v => Config.appearance.rounding = v
                    }
                }

                SettingRow {
                    label: "Text size"
                    keys: ["appearance.fontScale"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.appearance.fontScale
                        from: 0.8
                        to: 1.4
                        step: 0.01
                        decimals: 2
                        suffix: "×"
                        onMoved: v => Config.appearance.fontScale = v
                    }
                }

                SettingRow {
                    label: "Spacing"
                    keys: ["appearance.spacing"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.appearance.spacing
                        from: 0.6
                        to: 1.6
                        step: 0.01
                        decimals: 2
                        suffix: "×"
                        onMoved: v => Config.appearance.spacing = v
                    }
                }

                SettingRow {
                    label: "Panel opacity"
                    description: "Panels, popups, dock and the volume popup. The bar has its own opacity on the Bar page."
                    keys: ["appearance.panelOpacity"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.appearance.panelOpacity
                        from: 0
                        to: 1
                        step: 0.01
                        decimals: 2
                        onMoved: v => Config.appearance.panelOpacity = v
                    }
                }

                SettingRow {
                    label: "Blur behind the shell"
                    description: "Hyprland blurs what's behind the bar and panels when they're see-through"
                    keys: ["appearance.blur"]

                    MSwitch {
                        checked: Config.appearance.blur
                        onToggled: Config.appearance.blur = !Config.appearance.blur
                    }
                }

                SettingRow {
                    label: "Bar blurs only the wallpaper"
                    description: "Xray. Applies after mochi restarts."
                    keys: ["appearance.barXray"]

                    MSwitch {
                        checked: Config.appearance.barXray
                        onToggled: Config.appearance.barXray = !Config.appearance.barXray
                    }
                }

                SettingRow {
                    label: "Panels blur only the wallpaper"
                    description: "Off = panels blur the windows behind them. Applies to newly opened panels."
                    keys: ["appearance.panelXray"]

                    MSwitch {
                        checked: Config.appearance.panelXray
                        onToggled: Config.appearance.panelXray = !Config.appearance.panelXray
                    }
                }

                SettingRow {
                    label: "Panel shadows"
                    keys: ["appearance.shadows"]

                    MSwitch {
                        checked: Config.appearance.shadows
                        onToggled: Config.appearance.shadows = !Config.appearance.shadows
                    }
                }

                SettingRow {
                    label: "Rounded screen corners"
                    keys: ["appearance.screenCorners"]
                    description: "0 turns them off"
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.appearance.screenCorners
                        from: 0
                        to: 40
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.appearance.screenCorners = Math.round(v)
                    }
                }
            }
        }
    }

    Component {
        id: motionPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Animations"
                icon: "animation"

                SettingRow {
                    label: "Animations"
                    keys: ["animation.enabled"]

                    MSwitch {
                        checked: Config.animation.enabled
                        onToggled: Config.animation.enabled = !Config.animation.enabled
                    }
                }

                SettingRow {
                    label: "Bounciness"
                    keys: ["animation.bounce"]
                    description: "Every bounce in the shell: 0 is calm, 1 is Material 3 Expressive, 2 and up is pure jelly"
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.animation.bounce
                        from: 0
                        to: 3
                        step: 0.01
                        decimals: 2
                        onMoved: v => Config.animation.bounce = v
                    }
                }

                SettingRow {
                    label: "Speed"
                    keys: ["animation.speed"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.animation.speed
                        from: 0.4
                        to: 2.5
                        step: 0.01
                        decimals: 2
                        suffix: "×"
                        onMoved: v => Config.animation.speed = v
                    }
                }
            }
        }
    }

    Component {
        id: barPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Shape"
                icon: "toolbar"

                SettingRow {
                    label: "Style"
                    keys: ["bar.style"]

                    Choice {
                        value: Config.bar.style
                        options: [
                            {
                                value: "islands",
                                label: "Islands"
                            },
                            {
                                value: "floating",
                                label: "Floating"
                            },
                            {
                                value: "solid",
                                label: "Solid"
                            }
                        ]
                        onPicked: v => Config.bar.style = v
                    }
                }

                SettingRow {
                    label: "Position"
                    keys: ["bar.position"]

                    Choice {
                        value: Config.bar.position
                        options: [
                            {
                                value: "top",
                                label: "Top"
                            },
                            {
                                value: "bottom",
                                label: "Bottom"
                            }
                        ]
                        onPicked: v => Config.bar.position = v
                    }
                }

                SettingRow {
                    label: "Height"
                    keys: ["bar.height"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.height
                        from: 28
                        to: 60
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.height = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Distance from the edge"
                    keys: ["bar.margin"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.margin
                        from: 0
                        to: 24
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.margin = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Fully rounded"
                    keys: ["bar.radius"]

                    MSwitch {
                        checked: Config.bar.radius < 0
                        onToggled: Config.bar.radius = Config.bar.radius < 0 ? 12 : -1
                    }
                }

                SettingRow {
                    visible: Config.bar.radius >= 0
                    label: "Corner radius"
                    keys: ["bar.radius"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Math.max(0, Config.bar.radius)
                        from: 0
                        to: 30
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.radius = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Inner padding"
                    keys: ["bar.padding"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.padding
                        from: 0
                        to: 16
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.padding = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Space between modules"
                    keys: ["bar.spacing"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.spacing
                        from: 0
                        to: 16
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.spacing = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Module pill inset"
                    keys: ["bar.chipInset"]
                    description: "Space above and below each module's pill"
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.chipInset
                        from: 0
                        to: 10
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.chipInset = Math.round(v)
                    }
                }
            }

            Section {
                width: parent.width
                title: "Look"
                icon: "format_paint"

                SettingRow {
                    label: "Background"
                    keys: ["bar.background"]
                    wide: true

                    Choice {
                        value: Config.bar.background
                        options: [
                            {
                                value: "surface",
                                label: "Surface"
                            },
                            {
                                value: "surfaceContainer",
                                label: "Container"
                            },
                            {
                                value: "surfaceContainerHighest",
                                label: "High"
                            },
                            {
                                value: "secondaryContainer",
                                label: "Tinted"
                            },
                            {
                                value: "primaryContainer",
                                label: "Accent"
                            }
                        ]
                        onPicked: v => Config.bar.background = v
                    }
                }

                SettingRow {
                    label: "Background opacity"
                    keys: ["bar.opacity"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.opacity
                        from: 0
                        to: 1
                        step: 0.01
                        decimals: 2
                        onMoved: v => Config.bar.opacity = v
                    }
                }

                SettingRow {
                    label: "Border"
                    keys: ["bar.border.width"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.border.width
                        from: 0
                        to: 4
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.border.width = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Icon size"
                    keys: ["bar.iconSize"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.iconSize
                        from: 12
                        to: 28
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.iconSize = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Text size"
                    keys: ["bar.fontScale"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.fontScale
                        from: 0.7
                        to: 1.5
                        step: 0.01
                        decimals: 2
                        suffix: "×"
                        onMoved: v => Config.bar.fontScale = v
                    }
                }
            }

            Section {
                width: parent.width
                title: "Shadow"
                icon: "shadow"

                SettingRow {
                    label: "Bar shadow"
                    keys: ["bar.shadow.enabled"]

                    MSwitch {
                        checked: Config.bar.shadow.enabled
                        onToggled: Config.bar.shadow.enabled = !Config.bar.shadow.enabled
                    }
                }

                SettingRow {
                    visible: Config.bar.shadow.enabled
                    label: "Strength"
                    keys: ["bar.shadow.opacity"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.shadow.opacity
                        from: 0
                        to: 1
                        step: 0.01
                        decimals: 2
                        onMoved: v => Config.bar.shadow.opacity = v
                    }
                }

                SettingRow {
                    visible: Config.bar.shadow.enabled
                    label: "Softness"
                    keys: ["bar.shadow.blur"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.shadow.blur
                        from: 2
                        to: 40
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.shadow.blur = Math.round(v)
                    }
                }

                SettingRow {
                    visible: Config.bar.shadow.enabled
                    label: "Drop"
                    keys: ["bar.shadow.offsetY"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.shadow.offsetY
                        from: 0
                        to: 12
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.shadow.offsetY = Math.round(v)
                    }
                }
            }

            Section {
                width: parent.width
                title: "Modules"
                icon: "widgets"

                SettingRow {
                    label: "Launcher icon"
                    keys: ["bar.launcherIcon", "bar.launcherSymbol", "bar.launcherImage", "bar.launcherTint"]

                    Choice {
                        value: Config.bar.launcherIcon
                        options: [
                            {
                                value: "mochi",
                                label: "Mochi"
                            },
                            {
                                value: "distro",
                                label: "Distro logo"
                            },
                            {
                                value: "symbol",
                                label: "Icon"
                            },
                            {
                                value: "image",
                                label: "Image"
                            }
                        ]
                        onPicked: v => Config.bar.launcherIcon = v
                    }
                }

                SettingRow {
                    visible: Config.bar.launcherIcon === "symbol"
                    label: "Icon"
                    description: "Pick one, or type any Material Symbols name (fonts.google.com/icons)"
                    keys: ["bar.launcherSymbol"]
                    wide: true

                    Column {
                        width: parent.width
                        spacing: Style.gapSm

                        Flow {
                            width: parent.width
                            spacing: Style.gapXs

                            Repeater {
                                model: ["apps", "grid_view", "rocket_launch", "bubble_chart", "cookie", "pets", "eco", "spa", "star", "bolt", "favorite", "explore", "terminal", "blur_on"]

                                IconButton {
                                    required property string modelData

                                    icon: modelData
                                    toggled: Config.bar.launcherSymbol === modelData
                                    onClicked: Config.bar.launcherSymbol = modelData
                                }
                            }
                        }

                        TextSetting {
                            width: parent.width
                            value: Config.bar.launcherSymbol
                            onCommitted: v => Config.bar.launcherSymbol = v.trim()
                        }
                    }
                }

                SettingRow {
                    visible: Config.bar.launcherIcon === "image"
                    label: "Image file"
                    description: "A PNG or SVG (~ works). Until it's set, or if it can't be read, the mochi shows."
                    keys: ["bar.launcherImage"]
                    wide: true

                    TextSetting {
                        value: Config.bar.launcherImage
                        placeholder: "~/Pictures/logo.svg"
                        onCommitted: v => Config.bar.launcherImage = v.trim()
                    }
                }

                SettingRow {
                    visible: Config.bar.launcherIcon === "distro" || Config.bar.launcherIcon === "image"
                    label: "Theme color"
                    description: "Draw it in the theme color instead of its own colors"
                    keys: ["bar.launcherTint"]

                    MSwitch {
                        checked: Config.bar.launcherTint
                        onToggled: Config.bar.launcherTint = !Config.bar.launcherTint
                    }
                }

                SettingRow {
                    label: "Workspaces"
                    keys: ["bar.workspaces.style"]

                    Choice {
                        value: Config.bar.workspaces.style
                        options: [
                            {
                                value: "numbers",
                                label: "Numbers"
                            },
                            {
                                value: "dots",
                                label: "Dots"
                            },
                            {
                                value: "pills",
                                label: "Pills"
                            }
                        ]
                        onPicked: v => Config.bar.workspaces.style = v
                    }
                }

                SettingRow {
                    label: "Workspace slots"
                    keys: ["bar.workspaces.max"]
                    description: "Past the last slot the strip slides along"
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.workspaces.max
                        from: 3
                        to: 20
                        step: 1
                        decimals: 0
                        onMoved: v => Config.bar.workspaces.max = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Clock"
                    keys: ["clock.use24h", "clock.showSeconds", "clock.showDate"]
                    wide: true

                    Flow {
                        width: parent.width
                        spacing: Style.gapXs

                        Repeater {
                            model: [["use24h", "24-hour"], ["showSeconds", "Seconds"], ["showDate", "Date"]]

                            MButton {
                                required property var modelData

                                text: modelData[1]
                                icon: Config.clock[modelData[0]] ? "check" : ""
                                variant: Config.clock[modelData[0]] ? "filled" : "outlined"
                                buttonHeight: 32
                                onClicked: Config.clock[modelData[0]] = !Config.clock[modelData[0]]
                            }
                        }
                    }
                }

                SettingRow {
                    label: "Status icons"
                    keys: ["bar.status.network", "bar.status.vpn", "bar.status.bluetooth", "bar.status.volume", "bar.status.microphone", "bar.status.dnd", "bar.status.badge"]
                    wide: true

                    Flow {
                        width: parent.width
                        spacing: Style.gapXs

                        Repeater {
                            model: [["network", "Network"], ["vpn", "VPN"], ["bluetooth", "Bluetooth"], ["volume", "Volume"], ["microphone", "Mic muted"], ["dnd", "Do not disturb"], ["badge", "Unread count"]]

                            MButton {
                                required property var modelData

                                text: modelData[1]
                                icon: Config.bar.status[modelData[0]] ? "check" : ""
                                variant: Config.bar.status[modelData[0]] ? "filled" : "outlined"
                                buttonHeight: 32
                                onClicked: Config.bar.status[modelData[0]] = !Config.bar.status[modelData[0]]
                            }
                        }
                    }
                }

                SettingRow {
                    label: "System usage"
                    keys: ["bar.system.cpu", "bar.system.memory"]
                    wide: true

                    Flow {
                        width: parent.width
                        spacing: Style.gapXs

                        Repeater {
                            model: [["cpu", "CPU"], ["memory", "Memory"]]

                            MButton {
                                required property var modelData

                                text: modelData[1]
                                icon: Config.bar.system[modelData[0]] ? "check" : ""
                                variant: Config.bar.system[modelData[0]] ? "filled" : "outlined"
                                buttonHeight: 32
                                onClicked: Config.bar.system[modelData[0]] = !Config.bar.system[modelData[0]]
                            }
                        }
                    }
                }

                SettingRow {
                    label: "Window title width"
                    keys: ["bar.windowTitleWidth"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.windowTitleWidth
                        from: 80
                        to: 600
                        step: 10
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.windowTitleWidth = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Media title width"
                    keys: ["bar.mediaWidth"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.mediaWidth
                        from: 60
                        to: 400
                        step: 10
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.mediaWidth = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Running apps"
                    description: "Which windows the running apps module shows"
                    keys: ["bar.taskbar.scope"]

                    Choice {
                        value: Config.bar.taskbar.scope
                        options: [
                            {
                                value: "monitor",
                                label: "This monitor"
                            },
                            {
                                value: "workspace",
                                label: "Workspace"
                            },
                            {
                                value: "all",
                                label: "All"
                            }
                        ]
                        onPicked: v => Config.bar.taskbar.scope = v
                    }
                }

                SettingRow {
                    label: "Group windows by app"
                    keys: ["bar.taskbar.group"]

                    MSwitch {
                        checked: Config.bar.taskbar.group
                        onToggled: Config.bar.taskbar.group = !Config.bar.taskbar.group
                    }
                }

                SettingRow {
                    label: "Network speed"
                    keys: ["bar.netSpeed.download", "bar.netSpeed.upload", "bar.netSpeed.bits"]
                    wide: true

                    Flow {
                        width: parent.width
                        spacing: Style.gapXs

                        Repeater {
                            model: [["download", "Download"], ["upload", "Upload"], ["bits", "Bits (Mb/s)"]]

                            MButton {
                                required property var modelData

                                text: modelData[1]
                                icon: Config.bar.netSpeed[modelData[0]] ? "check" : ""
                                variant: Config.bar.netSpeed[modelData[0]] ? "filled" : "outlined"
                                buttonHeight: 32
                                onClicked: Config.bar.netSpeed[modelData[0]] = !Config.bar.netSpeed[modelData[0]]
                            }
                        }
                    }
                }

                SettingRow {
                    label: "Caps / Num Lock"
                    keys: ["bar.lockKeys.caps", "bar.lockKeys.num", "bar.lockKeys.hideWhenOff"]
                    wide: true

                    Flow {
                        width: parent.width
                        spacing: Style.gapXs

                        Repeater {
                            model: [["caps", "Caps Lock"], ["num", "Num Lock"], ["hideWhenOff", "Only while on"]]

                            MButton {
                                required property var modelData

                                text: modelData[1]
                                icon: Config.bar.lockKeys[modelData[0]] ? "check" : ""
                                variant: Config.bar.lockKeys[modelData[0]] ? "filled" : "outlined"
                                buttonHeight: 32
                                onClicked: Config.bar.lockKeys[modelData[0]] = !Config.bar.lockKeys[modelData[0]]
                            }
                        }
                    }
                }

                SettingRow {
                    label: "Audio visualizer bars"
                    description: "Needs cava"
                    keys: ["bar.visualizer.bars"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.visualizer.bars
                        from: 4
                        to: 32
                        step: 1
                        decimals: 0
                        onMoved: v => Config.bar.visualizer.bars = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Visualizer only while playing"
                    keys: ["bar.visualizer.onlyWhilePlaying"]

                    MSwitch {
                        checked: Config.bar.visualizer.onlyWhilePlaying
                        onToggled: Config.bar.visualizer.onlyWhilePlaying = !Config.bar.visualizer.onlyWhilePlaying
                    }
                }

                SettingRow {
                    label: "Spacer width"
                    keys: ["bar.spacerWidth"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.bar.spacerWidth
                        from: 2
                        to: 80
                        step: 1
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.bar.spacerWidth = Math.round(v)
                    }
                }
            }

            Section {
                width: parent.width
                title: "Custom modules"
                icon: "extension"

                CustomModules {}
            }
        }
    }

    Component {
        id: layoutPage

        LayoutEditor {}
    }

    Component {
        id: alertsPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Notifications"
                icon: "notifications"

                SettingRow {
                    label: "Do not disturb"
                    keys: ["notifications.dnd"]
                    description: "Only critical notifications pop up"

                    MSwitch {
                        checked: Config.notifications.dnd
                        onToggled: Notifs.toggleDnd()
                    }
                }

                SettingRow {
                    label: "Popup time"
                    keys: ["notifications.timeout"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.notifications.timeout / 1000
                        from: 2
                        to: 15
                        step: 1
                        decimals: 0
                        suffix: "s"
                        onMoved: v => Config.notifications.timeout = Math.round(v) * 1000
                    }
                }

                SettingRow {
                    label: "Popups at once"
                    keys: ["notifications.maxPopups"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.notifications.maxPopups
                        from: 1
                        to: 8
                        step: 1
                        decimals: 0
                        onMoved: v => Config.notifications.maxPopups = Math.round(v)
                    }
                }
            }

            Section {
                width: parent.width
                title: "Apps"
                icon: "app_badging"

                SettingRow {
                    label: "Per-app notifications"
                    description: "Quiet: kept in the bell, no popup (critical ones still pop up). Muted: dropped."
                    keys: ["notifications.rules"]
                    wide: true

                    Column {
                        width: parent.width
                        spacing: Style.gapXs

                        MText {
                            visible: Notifs.knownApps.length === 0
                            text: "Apps show up here once they send a notification."
                            color: Colors.surfaceVariantContent
                            font.pixelSize: Style.textSm
                        }

                        Repeater {
                            model: Notifs.knownApps

                            Item {
                                id: appRule

                                required property string modelData

                                width: parent.width
                                height: 44

                                AppIcon {
                                    id: appIcon

                                    anchors.verticalCenter: parent.verticalCenter
                                    implicitSize: 24
                                    name: Apps.iconFor(appRule.modelData)
                                }

                                MText {
                                    anchors.left: appIcon.right
                                    anchors.leftMargin: Style.gapSm
                                    anchors.right: ruleChoice.left
                                    anchors.rightMargin: Style.gapSm
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: appRule.modelData
                                    elide: Text.ElideRight
                                }

                                Choice {
                                    id: ruleChoice

                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    value: Notifs.ruleFor(appRule.modelData)
                                    options: [
                                        {
                                            value: "normal",
                                            label: "Normal"
                                        },
                                        {
                                            value: "quiet",
                                            label: "Quiet"
                                        },
                                        {
                                            value: "mute",
                                            label: "Muted"
                                        }
                                    ]
                                    onPicked: v => Notifs.setRule(appRule.modelData, v)
                                }
                            }
                        }

                        TextSetting {
                            width: parent.width
                            value: ""
                            clearOnCommit: true
                            placeholder: "Add an app by name, as it shows on its notifications"
                            onCommitted: v => {
                                if (v.trim())
                                    Notifs.setRule(v.trim(), "quiet");
                            }
                        }
                    }
                }
            }

            Section {
                width: parent.width
                title: "Popups"
                icon: "volume_up"

                SettingRow {
                    label: "Popups"
                    description: "A bubble at the bottom of the screen when the volume or mic changes"
                    keys: ["osd.enabled"]

                    MSwitch {
                        checked: Config.osd.enabled
                        onToggled: Config.osd.enabled = !Config.osd.enabled
                    }
                }

                Repeater {
                    model: [
                        {
                            key: "lockKeys",
                            label: "Caps Lock and Num Lock"
                        },
                        {
                            key: "keyboardLayout",
                            label: "Keyboard layout"
                        },
                        {
                            key: "brightness",
                            label: "Brightness",
                            description: "From brightness keys (mochi ipc call brightness up / down) or scrolling the brightness chip"
                        }
                    ]

                    SettingRow {
                        id: osdRow

                        required property var modelData

                        visible: Config.osd.enabled
                        label: modelData.label
                        description: modelData.description ?? ""
                        keys: [`osd.${modelData.key}`]

                        MSwitch {
                            checked: Config.osd[osdRow.modelData.key]
                            onToggled: Config.osd[osdRow.modelData.key] = !Config.osd[osdRow.modelData.key]
                        }
                    }
                }

                SettingRow {
                    label: "Volume step"
                    keys: ["audio.step"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.audio.step * 100
                        from: 1
                        to: 20
                        step: 1
                        decimals: 0
                        suffix: "%"
                        onMoved: v => Config.audio.step = Math.round(v) / 100
                    }
                }
            }
        }
    }

    Component {
        id: systemPage

        Column {
            spacing: Style.gapLg

            Section {
                width: parent.width
                title: "Dock"
                icon: "dock_to_bottom"

                SettingRow {
                    label: "Dock"
                    keys: ["dock.enabled"]
                    description: "Pinned and running apps at the bottom. Right click an icon to pin it."

                    MSwitch {
                        checked: Config.dock.enabled
                        onToggled: Config.dock.enabled = !Config.dock.enabled
                    }
                }

                SettingRow {
                    visible: Config.dock.enabled
                    label: "Hide while windows are open"
                    keys: ["dock.autoHide"]

                    MSwitch {
                        checked: Config.dock.autoHide
                        onToggled: Config.dock.autoHide = !Config.dock.autoHide
                    }
                }

                SettingRow {
                    visible: Config.dock.enabled
                    label: "Magnify under the pointer"
                    keys: ["dock.magnify"]

                    MSwitch {
                        checked: Config.dock.magnify
                        onToggled: Config.dock.magnify = !Config.dock.magnify
                    }
                }

                SettingRow {
                    visible: Config.dock.enabled
                    label: "Show running apps"
                    keys: ["dock.showRunning"]

                    MSwitch {
                        checked: Config.dock.showRunning
                        onToggled: Config.dock.showRunning = !Config.dock.showRunning
                    }
                }

                SettingRow {
                    visible: Config.dock.enabled
                    label: "Icon size"
                    keys: ["dock.iconSize"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.dock.iconSize
                        from: 28
                        to: 80
                        step: 2
                        decimals: 0
                        suffix: "px"
                        onMoved: v => Config.dock.iconSize = Math.round(v)
                    }
                }
            }

            Section {
                width: parent.width
                title: "Lock screen"
                icon: "lock"

                SettingRow {
                    label: "Lock with"
                    keys: ["session.lock"]
                    description: "mochi's own lock screen, or a command such as hyprlock"

                    Choice {
                        value: Config.session.lock.trim() === "mochi" ? "mochi" : "command"
                        options: [
                            {
                                value: "mochi",
                                label: "mochi"
                            },
                            {
                                value: "command",
                                label: "Command"
                            }
                        ]
                        // "Command" keeps your own command; the default one only replaces "mochi"
                        onPicked: v => {
                            if (v === "mochi")
                                Config.session.lock = "mochi";
                            else if (Config.session.lock.trim() === "mochi")
                                Config.session.lock = "hyprlock || loginctl lock-session";
                        }
                    }
                }

                SettingRow {
                    visible: Config.session.lock.trim() !== "mochi"
                    label: "Lock command"
                    keys: ["session.lock"]
                    wide: true

                    TextSetting {
                        value: Config.session.lock
                        onCommitted: v => Config.session.lock = v
                    }
                }

                SettingRow {
                    label: "Try the lock screen"
                    description: "Opens a preview that doesn't lock anything. Escape closes it."

                    MButton {
                        text: "Preview"
                        icon: "visibility"
                        variant: "tonal"
                        onClicked: {
                            Ui.close();
                            Lock.startPreview();
                        }
                    }
                }
            }

            Section {
                width: parent.width
                title: "Alarms and timers"
                icon: "alarm"

                SettingRow {
                    label: "Sound"
                    description: "A sound file for alarms and timers; empty uses mochi's soft beeping"
                    keys: ["clock.alarmSound"]
                    wide: true

                    TextSetting {
                        value: Config.clock.alarmSound
                        placeholder: "Soft beeping"
                        onCommitted: v => Config.clock.alarmSound = v
                    }
                }

                SettingRow {
                    label: "Volume"
                    description: "Starts at a third of this and grows to it over 15 seconds"
                    keys: ["clock.volume"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.clock.volume
                        from: 5
                        to: 100
                        step: 5
                        decimals: 0
                        suffix: "%"
                        onMoved: v => Config.clock.volume = v
                    }
                }

                SettingRow {
                    label: "Snooze for"
                    keys: ["clock.snooze"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.clock.snooze
                        from: 1
                        to: 30
                        step: 1
                        decimals: 0
                        suffix: " min"
                        onMoved: v => Config.clock.snooze = v
                    }
                }

                SettingRow {
                    label: "Stop ringing after"
                    description: "A notification stays so you know you missed it"
                    keys: ["clock.ringMinutes"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.clock.ringMinutes
                        from: 1
                        to: 30
                        step: 1
                        decimals: 0
                        suffix: " min"
                        onMoved: v => Config.clock.ringMinutes = v
                    }
                }

                SettingRow {
                    label: "Try it"
                    description: "Rings like a timer that just ended"

                    MButton {
                        text: "Ring"
                        icon: "notifications_active"
                        variant: "tonal"
                        onClicked: Timers.ring("timer", "", "Test", "This is how it sounds")
                    }
                }
            }

            Section {
                id: calendars

                readonly property var list: Config.calendar.sources ?? []

                function setSource(i: int, changes: var): void {
                    Config.calendar.sources = list.map((c, j) => j === i ? Object.assign({}, c, changes) : c);
                }

                width: parent.width
                title: "Calendars"
                icon: "calendar_month"

                MText {
                    width: parent.width
                    wrapMode: Text.Wrap
                    text: "Events show in the calendar panel and At a glance. Google Calendar: open its settings, pick a calendar, and copy the \"Secret address in iCal format\". Any iCal link works too; CalDAV calendars (Nextcloud, iCloud, Fastmail) can be synced to a folder with vdirsyncer and added by path."
                    color: Colors.surfaceVariantContent
                    font.pixelSize: Style.textSm
                    bottomPadding: Style.gapSm
                }

                // keyed by position (see CustomModules): a commit replaces the whole list
                Repeater {
                    model: ScriptModel {
                        values: calendars.list.map((c, i) => i)
                    }

                    Rectangle {
                        id: source

                        required property int index
                        readonly property var modelData: calendars.list[index] ?? ({})

                        width: parent.width
                        height: fields.implicitHeight + Style.gapMd * 2
                        radius: Style.radiusLg
                        color: "transparent"
                        border.width: 1
                        border.color: Colors.outlineVariant

                        Column {
                            id: fields

                            x: Style.gapMd
                            y: Style.gapMd
                            width: parent.width - Style.gapMd * 2
                            spacing: Style.gapSm

                            Item {
                                width: parent.width
                                height: 40

                                TextSetting {
                                    anchors.left: parent.left
                                    anchors.right: removeSource.left
                                    anchors.rightMargin: Style.gapSm
                                    anchors.verticalCenter: parent.verticalCenter
                                    value: source.modelData.name ?? ""
                                    placeholder: "Name"
                                    onCommitted: v => calendars.setSource(source.index, {
                                        name: v
                                    })
                                }
                                IconButton {
                                    id: removeSource

                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    size: 32
                                    icon: "delete"
                                    onClicked: Config.calendar.sources = calendars.list.filter((c, j) => j !== source.index)
                                }
                            }

                            TextSetting {
                                width: parent.width
                                value: source.modelData.url || source.modelData.path || ""
                                placeholder: "https://...ics, webcal://... or ~/calendars/home"
                                // a link is a url, anything else a path
                                onCommitted: v => calendars.setSource(source.index, /^(https?|webcal):\/\//.test(v.trim()) ? {
                                    url: v.trim(),
                                    path: ""
                                } : {
                                    url: "",
                                    path: v.trim()
                                })
                            }
                        }
                    }
                }

                MText {
                    visible: Agenda.errors.length > 0
                    width: parent.width
                    wrapMode: Text.Wrap
                    text: Agenda.errors.join("\n")
                    color: Colors.error
                    font.pixelSize: Style.textSm
                }

                SettingRow {
                    label: Agenda.enabled ? `${Agenda.events.length} events loaded` : "No calendars yet"
                    keys: ["calendar.sources"]

                    Row {
                        spacing: Style.gapSm

                        MButton {
                            visible: Agenda.enabled
                            text: Agenda.loading ? "Updating" : "Refresh"
                            icon: "refresh"
                            variant: "outlined"
                            onClicked: Agenda.refresh()
                        }
                        MButton {
                            text: "Add calendar"
                            icon: "add"
                            variant: "tonal"
                            onClicked: Config.calendar.sources = [...calendars.list, {
                                    name: `Calendar ${calendars.list.length + 1}`,
                                    url: "",
                                    path: ""
                                }]
                        }
                    }
                }

                SettingRow {
                    label: "Remind me before events"
                    keys: ["calendar.remind"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.calendar.remind
                        from: 0
                        to: 60
                        step: 5
                        decimals: 0
                        suffix: " min"
                        zeroText: "Never"
                        onMoved: v => Config.calendar.remind = v
                    }
                }

                SettingRow {
                    label: "Check for changes every"
                    keys: ["calendar.refresh"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.calendar.refresh
                        from: 5
                        to: 120
                        step: 5
                        decimals: 0
                        suffix: " min"
                        onMoved: v => Config.calendar.refresh = v
                    }
                }
            }

            Section {
                width: parent.width
                title: "When idle"
                icon: "bedtime"

                SettingRow {
                    label: "Lock, screen off and sleep"
                    description: "After a while without input. Leave off if hypridle or similar already does it. Videos and keep awake hold it off."
                    keys: ["idle.enabled"]

                    MSwitch {
                        checked: Config.idle.enabled
                        onToggled: Config.idle.enabled = !Config.idle.enabled
                    }
                }

                Repeater {
                    model: [
                        {
                            key: "lockAfter",
                            label: "Lock after"
                        },
                        {
                            key: "screenOffAfter",
                            label: "Screens off after"
                        },
                        {
                            key: "suspendAfter",
                            label: "Sleep after"
                        }
                    ]

                    SettingRow {
                        id: idleRow

                        required property var modelData

                        visible: Config.idle.enabled
                        label: modelData.label
                        keys: [`idle.${modelData.key}`]
                        wide: true

                        ValueSlider {
                            width: parent.width
                            value: Config.idle[idleRow.modelData.key] ?? 0
                            from: 0
                            to: 120
                            step: 1
                            decimals: 0
                            suffix: " min"
                            zeroText: "Never"
                            onMoved: v => Config.idle[idleRow.modelData.key] = v
                        }
                    }
                }
            }

            Section {
                width: parent.width
                title: "Password prompts"
                icon: "admin_panel_settings"

                SettingRow {
                    label: "Ask for admin passwords"
                    description: Polkit.registered ? "mochi asks when an app needs admin rights" : Config.polkit.enabled ? "Another agent (like polkit-gnome) is answering; mochi takes over once it stops" : "Off: another agent has to answer"
                    keys: ["polkit.enabled"]

                    MSwitch {
                        checked: Config.polkit.enabled
                        onToggled: Config.polkit.enabled = !Config.polkit.enabled
                    }
                }
            }

            Section {
                width: parent.width
                title: "VPN"
                icon: "vpn_lock"

                SettingRow {
                    label: "Include Tailscale"
                    description: "Show Tailscale next to NetworkManager VPNs (switching it needs tailscale's operator permission)"
                    keys: ["vpn.tailscale"]

                    MSwitch {
                        checked: Config.vpn.tailscale
                        onToggled: Config.vpn.tailscale = !Config.vpn.tailscale
                    }
                }
            }

            Section {
                width: parent.width
                title: "Weather"
                icon: "partly_cloudy_day"

                SettingRow {
                    label: "Weather"
                    keys: ["weather.enabled"]

                    MSwitch {
                        checked: Config.weather.enabled
                        onToggled: Config.weather.enabled = !Config.weather.enabled
                    }
                }

                SettingRow {
                    label: "City"
                    keys: ["weather.location"]
                    description: Weather.notFound ? `Couldn't find "${Weather.notFound}". Try a bigger city nearby, or check the spelling` : Weather.place ? `Showing ${Weather.place}` : "Empty = guess from your IP"
                    wide: true

                    TextSetting {
                        value: Config.weather.location
                        placeholder: "e.g. Tel Aviv"
                        onCommitted: v => Config.weather.location = v
                    }
                }

                SettingRow {
                    label: "Fahrenheit"
                    keys: ["weather.fahrenheit"]

                    MSwitch {
                        checked: Config.weather.fahrenheit
                        onToggled: Config.weather.fahrenheit = !Config.weather.fahrenheit
                    }
                }
            }

            Section {
                width: parent.width
                title: "Wallpaper"
                icon: "wallpaper"

                SettingRow {
                    label: "Folder"
                    keys: ["wallpaper.dir"]
                    wide: true

                    TextSetting {
                        value: Config.wallpaper.dir
                        onCommitted: v => Config.wallpaper.dir = v
                    }
                }

                SettingRow {
                    label: "Set command"
                    keys: ["wallpaper.command"]
                    description: "{path} becomes the picture"
                    wide: true

                    TextSetting {
                        value: Config.wallpaper.command
                        onCommitted: v => Config.wallpaper.command = v
                    }
                }
            }

            Section {
                width: parent.width
                title: "Launcher"
                icon: "search"

                SettingRow {
                    label: "Results shown"
                    keys: ["launcher.maxResults"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.launcher.maxResults
                        from: 3
                        to: 12
                        step: 1
                        decimals: 0
                        onMoved: v => Config.launcher.maxResults = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Also search"
                    keys: ["launcher.windows", "launcher.actions", "launcher.calculator", "launcher.webSearch"]
                    wide: true

                    Flow {
                        width: parent.width
                        spacing: Style.gapXs

                        Repeater {
                            model: [["windows", "Open windows"], ["actions", "Shell actions"], ["calculator", "Calculator"], ["webSearch", "Web search"]]

                            MButton {
                                required property var modelData

                                text: modelData[1]
                                icon: Config.launcher[modelData[0]] ? "check" : ""
                                variant: Config.launcher[modelData[0]] ? "filled" : "outlined"
                                buttonHeight: 32
                                onClicked: Config.launcher[modelData[0]] = !Config.launcher[modelData[0]]
                            }
                        }
                    }
                }

                SettingRow {
                    label: "Terminal"
                    keys: ["launcher.terminal"]
                    wide: true

                    TextSetting {
                        value: Config.launcher.terminal
                        onCommitted: v => Config.launcher.terminal = v
                    }
                }

                SettingRow {
                    label: "Web search URL"
                    keys: ["launcher.searchUrl"]
                    description: "%s becomes your search"
                    wide: true

                    TextSetting {
                        value: Config.launcher.searchUrl
                        onCommitted: v => Config.launcher.searchUrl = v
                    }
                }
            }

            Section {
                width: parent.width
                title: "Display"
                icon: "desktop_windows"

                SettingRow {
                    label: "Night light warmth"
                    keys: ["nightLight.temperature"]
                    wide: true

                    ValueSlider {
                        width: parent.width
                        value: Config.nightLight.temperature
                        from: 2500
                        to: 6000
                        step: 100
                        decimals: 0
                        suffix: "K"
                        onMoved: v => Config.nightLight.temperature = Math.round(v)
                    }
                }

                SettingRow {
                    label: "Monitor brightness sliders"
                    keys: ["brightness.enabled"]
                    description: Brightness.available ? `${Brightness.monitors.length} monitor(s) over DDC` : "Needs ddcutil and i2c access"

                    MSwitch {
                        checked: Config.brightness.enabled
                        onToggled: Config.brightness.enabled = !Config.brightness.enabled
                    }
                }

                SettingRow {
                    label: "One slider for all monitors"
                    keys: ["brightness.linked"]

                    MSwitch {
                        checked: Config.brightness.linked
                        onToggled: Config.brightness.linked = !Config.brightness.linked
                    }
                }
            }

            Section {
                width: parent.width
                title: "Tools"
                icon: "build"

                SettingRow {
                    label: "Area screenshot"
                    keys: ["tools.screenshotArea"]
                    wide: true

                    TextSetting {
                        value: Config.tools.screenshotArea
                        onCommitted: v => Config.tools.screenshotArea = v
                    }
                }

                SettingRow {
                    label: "Screen screenshot"
                    keys: ["tools.screenshotScreen"]
                    wide: true

                    TextSetting {
                        value: Config.tools.screenshotScreen
                        onCommitted: v => Config.tools.screenshotScreen = v
                    }
                }

                SettingRow {
                    label: "Annotate screenshot"
                    keys: ["tools.screenshotEdit"]
                    wide: true

                    TextSetting {
                        value: Config.tools.screenshotEdit
                        onCommitted: v => Config.tools.screenshotEdit = v
                    }
                }

                SettingRow {
                    label: "Color picker"
                    keys: ["tools.colorPicker"]
                    wide: true

                    TextSetting {
                        value: Config.tools.colorPicker
                        onCommitted: v => Config.tools.colorPicker = v
                    }
                }

                SettingRow {
                    label: "Recordings folder"
                    keys: ["tools.recordDir"]
                    wide: true

                    TextSetting {
                        value: Config.tools.recordDir
                        onCommitted: v => Config.tools.recordDir = v
                    }
                }

                SettingRow {
                    label: "Record"
                    description: "What the record button captures (right click does the other)"
                    keys: ["tools.recordMode"]

                    Choice {
                        value: Config.tools.recordMode
                        options: [
                            {
                                value: "area",
                                label: "An area"
                            },
                            {
                                value: "screen",
                                label: "The screen"
                            }
                        ]
                        onPicked: v => Config.tools.recordMode = v
                    }
                }

                SettingRow {
                    label: "Record audio too"
                    keys: ["tools.recordAudio"]

                    MSwitch {
                        checked: Config.tools.recordAudio
                        onToggled: Config.tools.recordAudio = !Config.tools.recordAudio
                    }
                }

                SettingRow {
                    label: "Read text in"
                    description: `Pins the tesseract languages for the screen tools, joined with + (eng+heb). Empty: ${Snip.installed.length ? `the installed ones (${Snip.installed.join(", ")}), each tried alone and together, keeping the best read` : "English"}`
                    keys: ["tools.ocrLanguages"]
                    wide: true

                    TextSetting {
                        value: Config.tools.ocrLanguages
                        placeholder: Snip.installed.length ? `Installed: ${Snip.installed.join(", ")}` : "English"
                        onCommitted: v => Config.tools.ocrLanguages = v.trim()
                    }
                }

                SettingRow {
                    label: "Translate from"
                    description: "The language the text is in. Detect it, unless it keeps guessing wrong"
                    keys: ["tools.translateFrom"]
                    wide: true

                    LanguagePicker {
                        width: parent.width
                        allowDetect: true
                        value: Snip.source
                        onPicked: code => Snip.setSource(code)
                    }
                }

                SettingRow {
                    label: "Translate to"
                    description: "Translating sends the text to Google Translate"
                    keys: ["tools.translateTo", "tools.translateRecent"]
                    wide: true

                    LanguagePicker {
                        width: parent.width
                        value: Snip.target
                        onPicked: code => Snip.setTarget(code)
                    }
                }
            }

            Section {
                width: parent.width
                title: "Start over"
                icon: "restart_alt"

                SettingRow {
                    label: root.confirmReset ? "Sure? Every setting goes back to its default" : "Reset every setting"
                    description: "Your config file is rewritten with the defaults"

                    MButton {
                        text: root.confirmReset ? "Yes, reset" : "Reset everything"
                        icon: "restart_alt"
                        variant: root.confirmReset ? "filled" : "outlined"
                        onClicked: {
                            if (root.confirmReset) {
                                root.confirmReset = false;
                                Config.resetEverything();
                            } else {
                                root.confirmReset = true;
                                confirmTimer.restart();
                            }
                        }
                    }
                }
            }
        }
    }
}
