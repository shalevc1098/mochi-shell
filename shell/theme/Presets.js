.pragma library

// Ready-made color themes, and the 16 terminal colors for any palette.
//
// A theme names a handful of colors per variant; build() spreads them over every Material 3 role
// the shell uses. bg: the background; dim: below it (sidebars, wells); s1 / s2: raised surfaces,
// low to high; fg / fg2: text and quieter text; muted: outlines and hints; a1-a3: the accents
// (primary, secondary, tertiary); err: errors; ansi: the theme's own red, green, yellow, blue,
// magenta and cyan for terminals.

var themes = [
    {
        id: "catppuccin",
        name: "Catppuccin",
        dark: {
            bg: "#1e1e2e", dim: "#181825", s1: "#313244", s2: "#45475a",
            fg: "#cdd6f4", fg2: "#bac2de", muted: "#7f849c",
            a1: "#cba6f7", a2: "#89b4fa", a3: "#f5c2e7", err: "#f38ba8",
            ansi: ["#f38ba8", "#a6e3a1", "#f9e2af", "#89b4fa", "#f5c2e7", "#94e2d5"]
        },
        light: {
            bg: "#eff1f5", dim: "#e6e9ef", s1: "#ccd0da", s2: "#bcc0cc",
            fg: "#4c4f69", fg2: "#5c5f77", muted: "#8c8fa1",
            a1: "#8839ef", a2: "#1e66f5", a3: "#ea76cb", err: "#d20f39",
            ansi: ["#d20f39", "#40a02b", "#df8e1d", "#1e66f5", "#ea76cb", "#179299"]
        }
    },
    {
        id: "gruvbox",
        name: "Gruvbox",
        dark: {
            bg: "#282828", dim: "#1d2021", s1: "#3c3836", s2: "#504945",
            fg: "#ebdbb2", fg2: "#d5c4a1", muted: "#928374",
            a1: "#fabd2f", a2: "#8ec07c", a3: "#d3869b", err: "#fb4934",
            ansi: ["#fb4934", "#b8bb26", "#fabd2f", "#83a598", "#d3869b", "#8ec07c"]
        },
        light: {
            bg: "#fbf1c7", dim: "#f2e5bc", s1: "#ebdbb2", s2: "#d5c4a1",
            fg: "#3c3836", fg2: "#504945", muted: "#928374",
            a1: "#b57614", a2: "#427b58", a3: "#8f3f71", err: "#9d0006",
            ansi: ["#9d0006", "#79740e", "#b57614", "#076678", "#8f3f71", "#427b58"]
        }
    },
    {
        id: "nord",
        name: "Nord",
        dark: {
            bg: "#2e3440", dim: "#272c36", s1: "#3b4252", s2: "#434c5e",
            fg: "#eceff4", fg2: "#d8dee9", muted: "#616e88",
            a1: "#88c0d0", a2: "#81a1c1", a3: "#b48ead", err: "#bf616a",
            ansi: ["#bf616a", "#a3be8c", "#ebcb8b", "#81a1c1", "#b48ead", "#88c0d0"]
        },
        light: {
            bg: "#eceff4", dim: "#e5e9f0", s1: "#d8dee9", s2: "#c9d0dc",
            fg: "#2e3440", fg2: "#3b4252", muted: "#7b88a1",
            a1: "#5e81ac", a2: "#4c7a8a", a3: "#8f6d8a", err: "#bf616a",
            ansi: ["#a5424c", "#5f7d48", "#a8812e", "#5e81ac", "#8f6d8a", "#4c7a8a"]
        }
    },
    {
        id: "tokyonight",
        name: "Tokyo Night",
        dark: {
            bg: "#1a1b26", dim: "#16161e", s1: "#292e42", s2: "#3b4261",
            fg: "#c0caf5", fg2: "#a9b1d6", muted: "#565f89",
            a1: "#7aa2f7", a2: "#bb9af7", a3: "#7dcfff", err: "#f7768e",
            ansi: ["#f7768e", "#9ece6a", "#e0af68", "#7aa2f7", "#bb9af7", "#7dcfff"]
        },
        light: {
            bg: "#e1e2e7", dim: "#d0d5e3", s1: "#c4c8da", s2: "#b7c1e3",
            fg: "#3760bf", fg2: "#6172b0", muted: "#848cb5",
            a1: "#2e7de9", a2: "#9854f1", a3: "#007197", err: "#f52a65",
            ansi: ["#f52a65", "#587539", "#8c6c3e", "#2e7de9", "#9854f1", "#007197"]
        }
    },
    {
        id: "rosepine",
        name: "Rosé Pine",
        dark: {
            bg: "#191724", dim: "#13111e", s1: "#26233a", s2: "#403d52",
            fg: "#e0def4", fg2: "#908caa", muted: "#6e6a86",
            a1: "#c4a7e7", a2: "#ebbcba", a3: "#9ccfd8", err: "#eb6f92",
            ansi: ["#eb6f92", "#31748f", "#f6c177", "#9ccfd8", "#c4a7e7", "#ebbcba"]
        },
        light: {
            bg: "#faf4ed", dim: "#f4ede8", s1: "#f2e9e1", s2: "#dfdad9",
            fg: "#575279", fg2: "#797593", muted: "#9893a5",
            a1: "#907aa9", a2: "#d7827e", a3: "#56949f", err: "#b4637a",
            ansi: ["#b4637a", "#286983", "#ea9d34", "#56949f", "#907aa9", "#d7827e"]
        }
    },
    {
        id: "dracula",
        name: "Dracula",
        dark: {
            bg: "#282a36", dim: "#21222c", s1: "#343746", s2: "#44475a",
            fg: "#f8f8f2", fg2: "#e2e2dc", muted: "#6272a4",
            a1: "#bd93f9", a2: "#ff79c6", a3: "#8be9fd", err: "#ff5555",
            ansi: ["#ff5555", "#50fa7b", "#f1fa8c", "#bd93f9", "#ff79c6", "#8be9fd"]
        },
        light: {
            bg: "#fffbeb", dim: "#f5f1e1", s1: "#ece8d8", s2: "#dedacb",
            fg: "#1f1f1f", fg2: "#3d3d3d", muted: "#6c664b",
            a1: "#644ac9", a2: "#a3144d", a3: "#036a96", err: "#cb3a2a",
            ansi: ["#cb3a2a", "#14710a", "#846e15", "#644ac9", "#a3144d", "#036a96"]
        }
    },
    {
        id: "everforest",
        name: "Everforest",
        dark: {
            bg: "#2d353b", dim: "#232a2e", s1: "#343f44", s2: "#475258",
            fg: "#d3c6aa", fg2: "#9da9a0", muted: "#859289",
            a1: "#a7c080", a2: "#83c092", a3: "#d699b6", err: "#e67e80",
            ansi: ["#e67e80", "#a7c080", "#dbbc7f", "#7fbbb3", "#d699b6", "#83c092"]
        },
        light: {
            bg: "#fdf6e3", dim: "#f4f0d9", s1: "#efebd4", s2: "#e0dcc7",
            fg: "#5c6a72", fg2: "#829181", muted: "#939f91",
            a1: "#8da101", a2: "#35a77c", a3: "#df69ba", err: "#f85552",
            ansi: ["#f85552", "#8da101", "#dfa000", "#3a94c5", "#df69ba", "#35a77c"]
        }
    }
];

function find(id) {
    for (var i = 0; i < themes.length; i++)
        if (themes[i].id === id)
            return themes[i];
    return null;
}

function rgb(hex) {
    var n = parseInt(hex.slice(1, 7), 16);
    return [(n >> 16) & 255, (n >> 8) & 255, n & 255];
}

function hex(c) {
    var s = "#";
    for (var i = 0; i < 3; i++) {
        var v = Math.max(0, Math.min(255, Math.round(c[i])));
        s += (v < 16 ? "0" : "") + v.toString(16);
    }
    return s;
}

// a blended t of the way from a to b
function mix(a, b, t) {
    var x = rgb(a), y = rgb(b);
    return hex([x[0] + (y[0] - x[0]) * t, x[1] + (y[1] - x[1]) * t, x[2] + (y[2] - x[2]) * t]);
}

function hue(hexColor) {
    var c = rgb(hexColor), r = c[0] / 255, g = c[1] / 255, b = c[2] / 255;
    var max = Math.max(r, g, b), min = Math.min(r, g, b), d = max - min;
    if (d === 0)
        return -1; // gray: no hue to lean toward
    var h = max === r ? (g - b) / d % 6 : max === g ? (b - r) / d + 2 : (r - g) / d + 4;
    return (h * 60 + 360) % 360;
}

function fromHsl(h, s, l) {
    var c = (1 - Math.abs(2 * l - 1)) * s, x = c * (1 - Math.abs(h / 60 % 2 - 1)), m = l - c / 2;
    var p = h < 60 ? [c, x, 0] : h < 120 ? [x, c, 0] : h < 180 ? [0, c, x] : h < 240 ? [0, x, c] : h < 300 ? [x, 0, c] : [c, 0, x];
    return hex([(p[0] + m) * 255, (p[1] + m) * 255, (p[2] + m) * 255]);
}

// Every role, keyed by the shell's role names (Colors' properties), from a theme's variant.
function build(id, dark) {
    var t = find(id);
    if (!t)
        return null;
    var v = dark ? t.dark : t.light;
    var black = "#000000", white = "#ffffff";
    var p = {
        background: v.bg, backgroundContent: v.fg,
        surface: v.bg, surfaceContent: v.fg, surfaceDim: v.dim, surfaceBright: v.s2,
        surfaceContainerLowest: v.dim, surfaceContainerLow: mix(v.bg, v.s1, 0.35),
        surfaceContainer: mix(v.bg, v.s1, 0.7), surfaceContainerHigh: v.s1, surfaceContainerHighest: v.s2,
        surfaceVariant: v.s1, surfaceVariantContent: v.fg2,
        outline: v.muted, outlineVariant: v.s2,
        shadow: black, scrim: black,
        inverseSurface: v.fg, inverseOnSurface: v.bg, inversePrimary: mix(v.a1, v.bg, 0.45), surfaceTint: v.a1
    };
    // accents and their containers: text on an accent is the background color, which reads on
    // both light accents (dark themes) and deep ones (light themes)
    var accents = [["primary", v.a1], ["secondary", v.a2], ["tertiary", v.a3], ["error", v.err]];
    for (var i = 0; i < accents.length; i++) {
        var name = accents[i][0], c = accents[i][1];
        p[name] = c;
        p[name + "Content"] = v.bg;
        p[name + "Container"] = mix(v.bg, c, dark ? 0.28 : 0.2);
        p[name + "ContainerContent"] = mix(c, v.fg, dark ? 0.35 : 0.45);
        if (name !== "error") {
            p[name + "Fixed"] = mix(c, white, 0.55);
            p[name + "FixedDim"] = c;
            p[name + "FixedContent"] = mix(c, black, 0.8);
            p[name + "FixedVariantContent"] = mix(c, black, 0.55);
        }
    }
    var term = terminal(p, dark, v.ansi);
    for (var k in term)
        p[k] = term[k];
    return p;
}

// color0..color15 for terminals. A theme brings its own six hues; a generated palette gets the
// usual red, green, yellow... turned at most 10° toward its primary so they sit with it (a
// share of the distance instead turned red orange next to a teal primary).
function terminal(p, dark, ansi) {
    if (!ansi) {
        var lean = hue(p.primary), hues = [0, 125, 50, 215, 295, 180];
        ansi = [];
        for (var i = 0; i < hues.length; i++) {
            var h = hues[i];
            if (lean >= 0) {
                var d = ((lean - h + 540) % 360) - 180;
                h = (h + (d < 0 ? -1 : 1) * Math.min(Math.abs(d) * 0.5, 10) + 360) % 360;
            }
            ansi.push(fromHsl(h, dark ? 0.62 : 0.7, dark ? 0.72 : 0.38));
        }
    }
    var out = {
        color0: dark ? p.surfaceContainerHighest : p.surfaceContent,
        color7: dark ? p.surfaceVariantContent : p.surfaceContainerHighest,
        color8: p.outline,
        color15: dark ? p.surfaceContent : p.surfaceContainerHigh
    };
    for (var j = 0; j < 6; j++) {
        out["color" + (j + 1)] = ansi[j];
        out["color" + (j + 9)] = mix(ansi[j], dark ? "#ffffff" : "#000000", dark ? 0.18 : 0.12);
    }
    return out;
}
