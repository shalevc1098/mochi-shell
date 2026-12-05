pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.theme

// Screen-area tools: pick part of the screen (modules/snip/SnipPicker), then read the text in it
// (tesseract), translate that text (Google Translate) or search for it (the text with the
// launcher's search engine, the picture with Google Lens). Reading happens on this computer;
// only translating and searching send anything out, and only when asked to.
Singleton {
    id: root

    // what happens once the area is picked:
    // text (the result panel) | copy (to the clipboard) | translate (the panel, translated) |
    // search (the text on the web) | lens (the picture in Google Lens)
    property string mode: "text"
    property bool picking: false

    // the picked area, saved as a PNG; `shots` changes with every pick so images reload
    property string image: ""
    property int shots: 0

    property bool reading: false
    property string text: ""
    property string readError: ""

    property bool wantsTranslation: false
    property bool translating: false
    property string translation: ""
    property string detected: "" // the language Google found the text to be in
    property string translateError: ""
    property int request: 0

    // tesseract's installed languages (osd, the script detector, left out)
    property var installed: []

    readonly property string runDir: Quickshell.env("XDG_RUNTIME_DIR") || "/tmp"
    readonly property string imagePath: `${runDir}/mochi-snip.png`
    readonly property string lensPath: `${runDir}/mochi-lens.html`

    readonly property string systemLanguage: Qt.locale().name.split("_")[0] || "en"
    // the main language of the country your locale is for (en_DE: German, en_MX: Spanish), offered
    // right after your own in the translate pickers
    readonly property string regionLanguage: ({
            IL: "iw", ES: "es", MX: "es", AR: "es", CO: "es", CL: "es", PE: "es", FR: "fr", BE: "fr",
            DE: "de", AT: "de", CH: "de", IT: "it", PT: "pt", BR: "pt", NL: "nl", PL: "pl", RU: "ru",
            UA: "uk", TR: "tr", GR: "el", SE: "sv", NO: "no", DK: "da", FI: "fi", CZ: "cs", SK: "sk",
            HU: "hu", RO: "ro", BG: "bg", RS: "sr", HR: "hr", JP: "ja", KR: "ko", CN: "zh-CN",
            TW: "zh-TW", HK: "zh-TW", IN: "hi", PK: "ur", BD: "bn", ID: "id", MY: "ms", VN: "vi",
            TH: "th", PH: "tl", IR: "fa", SA: "ar", AE: "ar", EG: "ar", MA: "ar", DZ: "ar", IQ: "ar",
            JO: "ar", LB: "ar"
        })[Qt.locale().name.split("_")[1] ?? ""] ?? ""
    readonly property string target: Config.tools.translateTo || systemLanguage
    readonly property string source: Config.tools.translateFrom // "" = detect it

    // Every language Google Translate offers (code -> name, in the system's language), fetched
    // the first time a language is picked or text translated, then kept in the cache for a week.
    // The short list below stands in until then (or offline).
    property var allLanguages: ({})
    property bool languagesAsked: false
    readonly property var languageList: {
        const out = [];
        if (Object.keys(allLanguages).length) {
            for (const code in allLanguages)
                out.push({
                    code,
                    name: allLanguages[code]
                });
        } else {
            for (const l of languages)
                out.push({
                    code: l.code,
                    name: l.name
                });
        }
        return out.sort((a, b) => a.name.localeCompare(b.name));
    }
    // shown before searching: recent picks first, then these
    // the languages offered before you search, most widely used first
    readonly property var commonCodes: ["en", "es", "zh-CN", "hi", "ar", "fr", "pt", "ru", "ja", "de", "ko", "it", "tr", "pl", "uk", "nl", "iw"]
    readonly property string languageCache: `${Colors.cacheDir}/translate-languages.json`

    // Translation targets, with the tesseract code for reading each one.
    readonly property var languages: [
        {
            code: "en",
            name: "English",
            ocr: "eng"
        },
        {
            code: "he",
            name: "Hebrew",
            ocr: "heb"
        },
        {
            code: "ar",
            name: "Arabic",
            ocr: "ara"
        },
        {
            code: "ru",
            name: "Russian",
            ocr: "rus"
        },
        {
            code: "uk",
            name: "Ukrainian",
            ocr: "ukr"
        },
        {
            code: "es",
            name: "Spanish",
            ocr: "spa"
        },
        {
            code: "fr",
            name: "French",
            ocr: "fra"
        },
        {
            code: "de",
            name: "German",
            ocr: "deu"
        },
        {
            code: "it",
            name: "Italian",
            ocr: "ita"
        },
        {
            code: "pt",
            name: "Portuguese",
            ocr: "por"
        },
        {
            code: "nl",
            name: "Dutch",
            ocr: "nld"
        },
        {
            code: "pl",
            name: "Polish",
            ocr: "pol"
        },
        {
            code: "tr",
            name: "Turkish",
            ocr: "tur"
        },
        {
            code: "hi",
            name: "Hindi",
            ocr: "hin"
        },
        {
            code: "zh-CN",
            name: "Chinese",
            ocr: "chi_sim"
        },
        {
            code: "ja",
            name: "Japanese",
            ocr: "jpn"
        },
        {
            code: "ko",
            name: "Korean",
            ocr: "kor"
        }
    ]

    // Google lists Hebrew as "iw" (and answers with it) but takes "he" too
    function norm(code: string): string {
        return code === "he" ? "iw" : code;
    }
    function sameLanguage(a: string, b: string): bool {
        return norm(a) === norm(b);
    }

    function languageName(code: string): string {
        const c = norm(code);
        if (allLanguages[c])
            return allLanguages[c];
        return languages.find(l => norm(l.code) === c || l.code.split("-")[0] === c)?.name ?? code;
    }

    function ensureLanguages(): void {
        if (languagesAsked)
            return;
        languagesAsked = true; // gives the cache file its path, which loads it
    }

    function fetchLanguages(): void {
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || xhr.status !== 200)
                return;
            try {
                const d = JSON.parse(xhr.responseText);
                if (!d.tl || Object.keys(d.tl).length === 0)
                    return;
                root.allLanguages = d.tl;
                langCache.setText(JSON.stringify({
                    fetched: Date.now(),
                    hl: root.systemLanguage,
                    tl: d.tl
                }));
            } catch (e) {}
        };
        xhr.open("GET", `https://clients5.google.com/translate_a/l?client=dict-chrome-ex&hl=${encodeURIComponent(systemLanguage)}`);
        xhr.send();
    }

    // tesseract's code for the system's language: what a full install (100+ languages) reads with
    readonly property string systemOcr: languages.find(l => l.code.split("-")[0] === systemLanguage)?.ocr ?? "eng"

    // start picking an area; the panels close first so they aren't in the picture
    function start(m: string): void {
        if (picking)
            return;
        // a new pick while the last area is still being read: drop that read, or its text came
        // back under the new mode (a "copy" turning into a web search) and the new area was skipped
        if (reading) {
            ocr.stale = true;
            ocr.running = false;
            reading = false;
        }
        mode = m || "text";
        Ui.afterClose(() => root.picking = true);
    }

    function cancel(): void {
        picking = false;
    }

    // the picker saved the area
    function picked(path: string): void {
        picking = false;
        image = path;
        shots++;
        text = "";
        readError = "";
        request++; // drop a translation still on its way
        wantsTranslation = mode === "translate";
        translating = false;
        translation = "";
        detected = "";
        translateError = "";
        if (mode === "lens") {
            searchImage();
            return;
        }
        if (mode === "text" || mode === "translate")
            Ui.open("snip", "", undefined);
        read();
    }

    function read(): void {
        reading = true;
        ocr.stale = false;
        ocr.code = -1;
        ocr.streamDone = false;
        // helpers/ocr.py tries the installed languages and two thresholding methods at once and
        // keeps the best read (one fixed setup garbled or missed text on many screens)
        ocr.command = ["python3", "-I", `${Quickshell.shellDir}/helpers/ocr.py`, image, Config.tools.ocrLanguages, systemOcr];
        ocr.running = true;
    }

    function finishRead(out: string, code: int): void {
        reading = false;
        if (code === 127) {
            readError = "Reading text needs tesseract, which isn't installed";
            text = "";
        } else {
            readError = code === 0 ? "" : "Couldn't read the text in that area";
            // tesseract ends pages with a form feed, wraps mixed-direction runs in invisible
            // direction marks, and leaves trailing spaces and runs of blank lines
            text = out.replace(/[\f\u200e\u200f]/g, "").replace(/[ \t]+\n/g, "\n").replace(/\n{3,}/g, "\n\n").trim();
        }
        switch (mode) {
        case "copy":
            if (text) {
                copy(text);
                Notifs.notify("mochi-shell", "symbol:content_copy", "Copied the text", text.length > 160 ? `${text.slice(0, 160)}…` : text);
            } else {
                Notifs.notify("mochi-shell", "symbol:document_scanner", "No text found", readError || "Try a bigger area, or one with sharper text.");
            }
            break;
        case "search":
            if (text)
                searchText();
            else
                Notifs.notify("mochi-shell", "symbol:document_scanner", "No text found", readError || "Nothing to search for in that area.");
            break;
        case "translate":
            if (text)
                translate();
            break;
        }
    }

    function copy(s: string): void {
        Quickshell.clipboardText = s;
    }

    // the text, through the launcher's search engine
    function searchText(): void {
        if (!text)
            return;
        const q = text.replace(/\s+/g, " ").slice(0, 400);
        Quickshell.execDetached(["xdg-open", Config.launcher.searchUrl.replace("%s", encodeURIComponent(q))]);
        Ui.close();
    }

    // The picture, in Google Lens. A browser page can't be opened with a file attached, so this
    // writes a tiny local page holding the picture that posts it to Lens as soon as it opens:
    // the picture goes straight from the browser to Google, never through a third-party host.
    function searchImage(): void {
        if (!image)
            return;
        lens.command = ["sh", "-c", `{
  printf '%s' '<!doctype html><meta charset="utf-8"><title>Google Lens</title><body style="background:#1b1b1f;color:#c7c6ca;font:16px sans-serif;display:grid;place-items:center;height:90vh">Sending the picture to Google Lens…<form id="f" method="post" enctype="multipart/form-data" action="https://lens.google.com/v3/upload"><input type="file" name="encoded_image" id="i" hidden></form><script>const b=atob("'
  base64 -w0 "$1"
  printf '%s' '");const a=new Uint8Array(b.length);for(let k=0;k<b.length;k++)a[k]=b.charCodeAt(k);const t=new DataTransfer();t.items.add(new File([a],"screen.png",{type:"image/png"}));document.getElementById("i").files=t.files;document.getElementById("f").submit();</script>'
} > "$2" && exec setsid -f xdg-open "$2"`, "sh", image, lensPath];
        lens.running = true;
        Ui.close();
    }

    // through Google Translate's endpoint for its Chrome extension, straight from here, so
    // there's nothing to install (the older translate_a/single "gtx" one answers many networks
    // with a captcha page)
    function translate(): void {
        wantsTranslation = true;
        ensureLanguages();
        if (!text)
            return;
        const id = ++request;
        translating = true;
        translation = "";
        detected = "";
        translateError = "";
        const xhr = new XMLHttpRequest();
        xhr.onreadystatechange = () => {
            if (xhr.readyState !== XMLHttpRequest.DONE || id !== root.request)
                return;
            root.translating = false;
            if (xhr.status !== 200) {
                root.translateError = xhr.status === 0 ? "Couldn't reach Google Translate" : `Google Translate answered ${xhr.status}`;
                return;
            }
            // [[translation, detected language]] (just ["translation"] if the source is given)
            try {
                const d = JSON.parse(xhr.responseText);
                const parts = Array.isArray(d) ? d : [];
                root.translation = parts.map(p => Array.isArray(p) ? p[0] : p).join("\n").trim();
                root.detected = Array.isArray(parts[0]) ? parts[0][1] ?? "" : "";
            } catch (e) {
                root.translateError = "Couldn't understand Google Translate's answer";
            }
        };
        xhr.open("POST", `https://clients5.google.com/translate_a/t?client=dict-chrome-ex&sl=${encodeURIComponent(source || "auto")}&tl=${encodeURIComponent(target)}`);
        xhr.setRequestHeader("Content-Type", "application/x-www-form-urlencoded;charset=UTF-8");
        xhr.send(`q=${encodeURIComponent(text)}`);
    }

    function setTarget(code: string): void {
        Config.tools.translateTo = code;
        // remembered, so it's at hand next time without searching
        Config.tools.translateRecent = [code, ...Array.from(Config.tools.translateRecent).filter(c => !sameLanguage(c, code))].slice(0, 5);
        if (wantsTranslation && text)
            Qt.callLater(translate);
    }

    // "" = detect it
    function setSource(code: string): void {
        Config.tools.translateFrom = code;
        if (wantsTranslation && text)
            Qt.callLater(translate);
    }

    // done once both the output and the exit code are in, whichever comes first
    Process {
        id: ocr

        property int code: -1
        property bool streamDone: false
        property bool stale: false // its read was given up (a new pick started)

        function check(): void {
            if (code >= 0 && streamDone && !stale)
                root.finishRead(ocrOut.text, code);
        }

        stdout: StdioCollector {
            id: ocrOut

            onStreamFinished: {
                ocr.streamDone = true;
                ocr.check();
            }
        }
        onExited: code => {
            ocr.code = code;
            ocr.check();
        }
    }

    Process {
        id: lens
    }

    // the language list from the cache; fetched again when missing, a week old, or named in
    // another language than the system's now
    FileView {
        id: langCache

        path: root.languagesAsked ? root.languageCache : ""
        printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(text());
                if (d.tl && Object.keys(d.tl).length)
                    root.allLanguages = d.tl;
                if (d.hl === root.systemLanguage && Date.now() - (d.fetched ?? 0) < 7 * 86400000)
                    return;
            } catch (e) {}
            root.fetchLanguages();
        }
        onLoadFailed: root.fetchLanguages()
    }

    Process {
        running: true
        command: ["sh", "-c", "tesseract --list-langs 2>/dev/null"]
        stdout: StdioCollector {
            id: langsOut

            onStreamFinished: root.installed = langsOut.text.split("\n").slice(1).map(l => l.trim()).filter(l => l && l !== "osd")
        }
    }
}
