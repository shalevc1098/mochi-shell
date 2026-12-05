.pragma library

// Settings' search also finds a setting by the words people use for it ("transparency" finds
// opacity, "alt tab" the window switcher). Each group's words stand in for one another; a word
// typed is looked up by its start once it's 3 letters long ("transp").
const groups = [
    ["opacity", "transparency", "transparent", "see-through", "translucent", "alpha"],
    ["spacing", "space", "gap", "gaps", "padding", "margin", "room", "distance", "density", "compact", "spacious"],
    ["height", "thickness", "thick"],
    ["size", "big", "bigger", "small", "smaller", "scale", "zoom", "width", "wide"],
    ["round", "rounded", "roundness", "radius", "corner", "corners", "curve"],
    ["dark", "theme"],
    ["font", "typeface", "letters"],
    ["color", "colour", "colors", "colours", "palette", "accent", "tint", "matugen", "seed"],
    ["wallpaper", "background", "backdrop", "picture", "image", "photo"],
    ["animation", "animations", "motion", "bounce", "bouncy", "bounciness", "spring", "transition", "jelly", "overshoot", "smooth"],
    ["notification", "notifications", "alert", "alerts", "toast", "banner", "bell"],
    ["dnd", "disturb", "silent", "quiet"],
    ["popup", "popups", "osd", "bubble", "indicator"],
    ["sleep", "suspend", "hibernate"],
    ["shutdown", "shut", "poweroff"],
    ["reboot", "restart"],
    ["logout", "signout", "exit", "quit"],
    ["lock", "lockscreen", "locker", "password", "pam", "hyprlock"],
    ["idle", "inactive", "afk", "timeout", "screensaver", "hypridle"],
    ["wifi", "wi-fi", "wireless", "network", "internet", "ethernet"],
    ["bluetooth", "bt", "headphones", "earbuds", "headset", "controller"],
    ["volume", "sound", "audio", "speaker", "speakers", "loud", "loudness"],
    ["mic", "microphone"],
    ["brightness", "backlight", "dim", "ddc", "ddcutil"],
    ["blur", "frosted", "glass", "xray"],
    ["shadow", "shadows", "elevation", "depth"],
    ["clock", "24h", "hour"],
    ["weather", "forecast", "temperature", "celsius", "fahrenheit", "city", "location"],
    ["launcher", "spotlight", "rofi", "search"],
    ["dock", "taskbar", "pinned", "favorites"],
    ["workspace", "workspaces", "virtual", "desktops"],
    ["tray", "systray", "appindicator"],
    ["clipboard", "copy", "paste", "cliphist"],
    ["screenshot", "capture", "snip", "grab", "print", "ocr", "translate", "lens"],
    ["recording", "recorder", "video", "replay", "obs", "shadowplay", "gpu-screen-recorder"],
    ["switcher", "alt", "tab", "alttab", "alt-tab"],
    ["hot", "corners", "hotcorner"],
    ["profile", "profiles", "preset", "presets", "backup"],
    ["plugin", "plugins", "extension", "extensions", "addon", "addons"],
    ["calendar", "agenda", "events", "caldav", "ical", "icloud", "meeting"],
    ["alarm", "alarms", "timer", "timers", "stopwatch", "snooze"],
    ["monitor", "monitors", "display", "displays", "resolution", "hz", "vrr"],
    ["nightlight", "night", "warm", "warmth", "redshift", "gammastep", "wlsunset", "bluelight"],
    ["keyboard", "language", "keymap", "xkb", "caps"],
    ["avatar", "pfp", "user"],
    ["icon", "icons", "symbol", "glyph", "logo"],
    ["bar", "topbar", "statusbar", "waybar"],
    ["module", "modules", "widget", "widgets", "chip"],
    ["polkit", "admin", "sudo", "root", "authentication", "authenticate"],
    ["automation", "rules", "rule", "hooks", "hook", "trigger", "game", "gaming"],
    ["vpn", "wireguard", "tailscale", "openvpn"],
    ["usage", "screentime", "screen-time", "statistics", "stats"],
    ["cpu", "memory", "gpu", "disk", "processes", "usage"],
    ["media", "music", "player", "mpris", "spotify", "song", "playing"],
    ["visualizer", "cava", "spectrum", "equalizer"],
    ["battery", "charge", "charging", "plugged"],
    ["border", "outline", "stroke"],
];

// one way only: a typed word that also means these (but they don't mean it: "mode" finds the dark
// theme, while "theme" mustn't find every row that says mode)
const also = {
    mode: ["theme"],
    transparent: ["opacity"],
    shortcut: ["keybind", "number keys"],
    hotkey: ["keybind", "number keys"],
    keybind: ["keybind", "number keys"],
    // ready-made themes and the apps that can take the shell's colors, by name
    catppuccin: ["ready-made"],
    gruvbox: ["ready-made"],
    nord: ["ready-made"],
    dracula: ["ready-made"],
    everforest: ["ready-made"],
    tokyo: ["ready-made"],
    rose: ["ready-made"],
    kitty: ["terminals"],
    foot: ["terminals"],
    alacritty: ["terminals"],
    ghostty: ["terminals"],
    qt5ct: ["qt"],
    qt6ct: ["qt"],
    adwaita: ["gtk"],
    libadwaita: ["gtk"],
};

// the words a typed word stands for (itself first)
function variants(word) {
    const out = [word, ...(also[word] ?? [])];
    if (word.length < 3)
        return out;
    for (const g of groups)
        if (g.some(w => w.startsWith(word) || word.startsWith(w) && w.length >= 4))
            for (const w of g)
                if (!out.includes(w))
                    out.push(w);
    return out;
}

// `word` starting a word in `text` ("space" isn't in "monospace", "tall" isn't in "installed")
function startsWord(text, word) {
    for (let i = text.indexOf(word); i >= 0; i = text.indexOf(word, i + 1))
        if (i === 0 || !/[a-z0-9]/.test(text[i - 1]))
            return true;
    return false;
}

// whether `text` has the word typed (anywhere: it may be half typed), or one standing for it
function has(text, word) {
    return text.includes(word) || variants(word).slice(1).some(v => startsWord(text, v));
}
