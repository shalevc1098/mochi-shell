pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.theme

// Writes the shell's colors in other apps' formats (GTK, Qt, terminals) so they can match it,
// plus your own templates. mochi never edits an app's own config (it may be a read-only Nix
// file): each app's colors go in ~/.local/state/mochi-shell/colors and you include that file
// once (Settings > Colors > Other apps shows the line). Rewritten whenever the colors change.
Singleton {
    id: root

    readonly property string dir: `${Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"}/mochi-shell/colors`
    readonly property var enabled: Config.theme.apps ?? []
    property bool dirReady: false

    // file: what mochi writes in `dir`; config: the app's file to add `line` to
    readonly property var targets: [
        {
            id: "gtk",
            name: "GTK 4 / libadwaita",
            file: "gtk-4.0.css",
            config: "~/.config/gtk-4.0/gtk.css",
            line: `@import url("file://${dir}/gtk-4.0.css");`
        },
        {
            id: "gtk3",
            name: "GTK 3",
            file: "gtk-3.0.css",
            config: "~/.config/gtk-3.0/gtk.css",
            line: `@import url("file://${dir}/gtk-3.0.css");`
        },
        {
            id: "qt",
            name: "Qt (qt5ct / qt6ct)",
            file: "qt.conf",
            config: "~/.config/qt6ct/qt6ct.conf (or qt5ct), under [Appearance]",
            line: `custom_palette=true\ncolor_scheme_path=${dir}/qt.conf`
        },
        {
            id: "kitty",
            name: "kitty",
            file: "kitty.conf",
            config: "~/.config/kitty/kitty.conf",
            line: `include ${dir}/kitty.conf`
        },
        {
            id: "foot",
            name: "foot",
            file: "foot.ini",
            config: "~/.config/foot/foot.ini, at the top",
            line: `include=${dir}/foot.ini`
        },
        {
            id: "alacritty",
            name: "Alacritty",
            file: "alacritty.toml",
            config: "~/.config/alacritty/alacritty.toml",
            line: `[general]\nimport = ["${dir}/alacritty.toml"]`
        },
        {
            id: "ghostty",
            name: "Ghostty",
            file: "ghostty.conf",
            config: "~/.config/ghostty/config",
            line: `config-file = ${dir}/ghostty.conf`
        }
    ]

    function target(id: string): var {
        return targets.find(t => t.id === id) ?? null;
    }

    // ---- formats ----

    function bare(c: string): string {
        return (c ?? "#000000").replace("#", "");
    }

    // libadwaita's named colors (also read by adw-gtk3), from the shell's roles
    readonly property var gtkColors: [["accent_color", "primary"], ["accent_bg_color", "primary"], ["accent_fg_color", "primaryContent"], ["window_bg_color", "surface"], ["window_fg_color", "surfaceContent"], ["view_bg_color", "surfaceContainerLow"], ["view_fg_color", "surfaceContent"], ["headerbar_bg_color", "surfaceContainer"], ["headerbar_fg_color", "surfaceContent"], ["headerbar_border_color", "outlineVariant"], ["headerbar_backdrop_color", "surface"], ["sidebar_bg_color", "surfaceContainerLow"], ["sidebar_fg_color", "surfaceContent"], ["sidebar_backdrop_color", "surfaceContainerLow"], ["secondary_sidebar_bg_color", "surfaceContainerLowest"], ["secondary_sidebar_fg_color", "surfaceContent"], ["card_bg_color", "surfaceContainer"], ["card_fg_color", "surfaceContent"], ["dialog_bg_color", "surfaceContainerHigh"], ["dialog_fg_color", "surfaceContent"], ["popover_bg_color", "surfaceContainerHigh"], ["popover_fg_color", "surfaceContent"], ["thumbnail_bg_color", "surfaceContainerHigh"], ["thumbnail_fg_color", "surfaceContent"], ["destructive_color", "error"], ["destructive_bg_color", "error"], ["destructive_fg_color", "errorContent"], ["error_color", "error"], ["error_bg_color", "error"], ["error_fg_color", "errorContent"], ["success_color", "color2"], ["success_bg_color", "color2"], ["success_fg_color", "surface"], ["warning_color", "color3"], ["warning_bg_color", "color3"], ["warning_fg_color", "surface"]]

    function gtk(c: var, vars: bool): string {
        let s = "/* mochi-shell colors: rewritten when the shell's colors change */\n";
        for (const [name, role] of gtkColors)
            s += `@define-color ${name} ${c[role]};\n`;
        // libadwaita 1.6+ reads CSS variables (GTK 3 would warn about every one)
        if (vars) {
            s += "\n:root {\n";
            for (const [name, role] of gtkColors)
                s += `  --${name.replace(/_/g, "-")}: ${c[role]};\n`;
            s += "}\n";
        }
        return s;
    }

    // QPalette's roles in order: WindowText Button Light Midlight Dark Mid Text BrightText
    // ButtonText Base Window Shadow Highlight HighlightedText Link LinkVisited AlternateBase
    // NoRole ToolTipBase ToolTipText PlaceholderText (21: qt5ct wants no more)
    function qt(c: var): string {
        const active = [c.surfaceContent, c.surfaceContainerHigh, c.surfaceContainerHighest, c.surfaceContainerHigh, c.surfaceContainerLowest, c.surfaceContainer, c.surfaceContent, c.inverseSurface, c.surfaceContent, c.surfaceContainerLow, c.surface, c.shadow, c.primary, c.primaryContent, c.primary, c.tertiary, c.surfaceContainer, c.surface, c.surfaceContainerHighest, c.surfaceContent, c.outline];
        const disabled = active.slice();
        for (const i of [0, 6, 8])
            disabled[i] = c.outline;
        disabled[12] = c.surfaceContainerHighest;
        disabled[13] = c.outline;
        return `[ColorScheme]\nactive_colors=${active.join(", ")}\ndisabled_colors=${disabled.join(", ")}\ninactive_colors=${active.join(", ")}\n`;
    }

    function kitty(c: var): string {
        let s = `# mochi-shell colors\nforeground ${c.surfaceContent}\nbackground ${c.surface}\nselection_foreground ${c.primaryContainerContent}\nselection_background ${c.primaryContainer}\ncursor ${c.primary}\ncursor_text_color ${c.primaryContent}\nurl_color ${c.tertiary}\nactive_border_color ${c.primary}\ninactive_border_color ${c.outlineVariant}\nbell_border_color ${c.error}\ntab_bar_background ${c.surfaceContainerLowest}\nactive_tab_foreground ${c.primaryContent}\nactive_tab_background ${c.primary}\ninactive_tab_foreground ${c.surfaceVariantContent}\ninactive_tab_background ${c.surfaceContainer}\nmark1_foreground ${c.primaryContent}\nmark1_background ${c.primary}\n`;
        for (let i = 0; i < 16; i++)
            s += `color${i} ${c["color" + i]}\n`;
        return s;
    }

    function foot(c: var): string {
        let body = `foreground=${bare(c.surfaceContent)}\nbackground=${bare(c.surface)}\nselection-foreground=${bare(c.primaryContainerContent)}\nselection-background=${bare(c.primaryContainer)}\ncursor=${bare(c.primaryContent)} ${bare(c.primary)}\nurls=${bare(c.tertiary)}\n`;
        for (let i = 0; i < 8; i++)
            body += `regular${i}=${bare(c["color" + i])}\nbright${i}=${bare(c["color" + (i + 8)])}\n`;
        // foot 1.25+ keeps a dark and a light set; the shell's current one goes in both
        return `# mochi-shell colors\n[colors-dark]\n${body}\n[colors-light]\n${body}`;
    }

    function alacritty(c: var): string {
        const names = ["black", "red", "green", "yellow", "blue", "magenta", "cyan", "white"];
        let s = `# mochi-shell colors\n[colors.primary]\nbackground = "${c.surface}"\nforeground = "${c.surfaceContent}"\n\n[colors.cursor]\ntext = "${c.primaryContent}"\ncursor = "${c.primary}"\n\n[colors.selection]\ntext = "${c.primaryContainerContent}"\nbackground = "${c.primaryContainer}"\n`;
        for (const [group, offset] of [["normal", 0], ["bright", 8]]) {
            s += `\n[colors.${group}]\n`;
            for (let i = 0; i < 8; i++)
                s += `${names[i]} = "${c["color" + (i + offset)]}"\n`;
        }
        return s;
    }

    function ghostty(c: var): string {
        let s = `# mochi-shell colors\nbackground = ${c.surface}\nforeground = ${c.surfaceContent}\ncursor-color = ${c.primary}\ncursor-text = ${c.primaryContent}\nselection-background = ${c.primaryContainer}\nselection-foreground = ${c.primaryContainerContent}\n`;
        for (let i = 0; i < 16; i++)
            s += `palette = ${i}=${c["color" + i]}\n`;
        return s;
    }

    function render(id: string, c: var): string {
        switch (id) {
        case "gtk":
            return gtk(c, true);
        case "gtk3":
            return gtk(c, false);
        case "qt":
            return qt(c);
        case "kitty":
            return kitty(c);
        case "foot":
            return foot(c);
        case "alacritty":
            return alacritty(c);
        case "ghostty":
            return ghostty(c);
        }
        return "";
    }

    // {{primary}}, {{on_primary}}, {{surface_container}}, {{color4}}, {{mode}}; add .strip for
    // no "#", .rgb for "r, g, b". Unknown names are left as they are.
    function fill(text: string): string {
        const c = Colors.current;
        return text.replace(/\{\{\s*([A-Za-z0-9_]+)(?:\.(strip|rgb))?\s*\}\}/g, (all, key, form) => {
            if (key === "mode")
                return Colors.mode;
            let name = key.replace(/_([a-z0-9])/g, (_, ch) => ch.toUpperCase());
            if (/^on[A-Z]/.test(name))
                name = name[2].toLowerCase() + name.slice(3) + "Content";
            const v = c[name];
            if (typeof v !== "string")
                return all;
            if (form === "strip")
                return bare(v);
            if (form === "rgb") {
                const n = parseInt(bare(v), 16);
                return `${(n >> 16) & 255}, ${(n >> 8) & 255}, ${n & 255}`;
            }
            return v;
        });
    }

    // ---- writing ----

    function writeAll(): void {
        const c = Colors.current;
        if (!dirReady || c.primary === undefined)
            return;
        let kittyChanged = false;
        for (const file of outputs.instances) {
            if (!root.enabled.includes(file.modelData.id))
                continue;
            const text = render(file.modelData.id, c);
            // unchanged files aren't rewritten, so apps aren't nudged to reload for nothing
            if (file.text() === text)
                continue;
            file.setText(text);
            if (file.modelData.id === "kitty")
                kittyChanged = true;
        }
        // kitty reloads its config (and the included colors) on SIGUSR1; Nix's wrapper renames
        // its process to .kitty-wrapped
        if (kittyChanged)
            Quickshell.execDetached(["pkill", "-USR1", "-x", "kitty|\\.kitty-wrapped"]);
        for (const t of templates.instances)
            t.render();
    }

    Timer {
        id: writeTimer

        interval: 400
        onTriggered: root.writeAll()
    }

    Connections {
        target: Colors

        function onApplied(): void {
            writeTimer.restart();
        }
    }

    onEnabledChanged: writeTimer.restart()

    Process {
        running: true
        command: ["mkdir", "-p", root.dir]
        onExited: {
            root.dirReady = true;
            writeTimer.restart();
        }
    }

    Variants {
        id: outputs

        model: root.targets

        FileView {
            required property var modelData

            path: `${root.dir}/${modelData.file}`
            blockLoading: true
            printErrors: false
        }
    }

    Variants {
        id: templates

        model: Config.theme.templates ?? []

        FileView {
            id: input

            required property var modelData

            function render(): void {
                if (!loaded || !output.path || Colors.current.primary === undefined)
                    return;
                const text = root.fill(input.text());
                if (output.text() !== text)
                    output.setText(text);
            }

            path: Colors.expand(modelData?.input ?? "")
            watchChanges: true
            printErrors: false
            onFileChanged: reload()
            onLoaded: render()

            property FileView output: FileView {
                path: Colors.expand(input.modelData?.output ?? "")
                blockLoading: true
                printErrors: false
            }
        }
    }
}
