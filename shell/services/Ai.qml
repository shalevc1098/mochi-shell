pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// The AI chat (modules/ai): the conversation, and helpers/ai.py, which talks to the provider
// picked in Settings and streams the answer back. Keys never pass through here except once,
// in the environment of the helper that saves them (keyring, else a private file).
Singleton {
    id: root

    readonly property string helper: `${Quickshell.shellDir}/helpers/ai.py`

    // kind: the API it speaks; base: its address ("" = the helper's default); model: the default
    readonly property var providers: [
        {
            id: "anthropic",
            label: "Claude",
            name: "Anthropic",
            kind: "anthropic",
            base: "",
            key: true,
            model: "claude-opus-5-5",
            keyAt: "console.anthropic.com/settings/keys",
            env: "ANTHROPIC_API_KEY"
        },
        {
            id: "openai",
            label: "OpenAI",
            name: "OpenAI",
            kind: "openai",
            base: "https://api.openai.com/v1",
            key: true,
            model: "",
            keyAt: "platform.openai.com/api-keys",
            env: "OPENAI_API_KEY"
        },
        {
            id: "gemini",
            label: "Gemini",
            name: "Google Gemini",
            kind: "gemini",
            base: "",
            key: true,
            model: "",
            keyAt: "aistudio.google.com/apikey",
            env: "GEMINI_API_KEY"
        },
        {
            id: "openrouter",
            label: "OpenRouter",
            name: "OpenRouter",
            kind: "openai",
            base: "https://openrouter.ai/api/v1",
            key: true,
            model: "",
            keyAt: "openrouter.ai/keys",
            env: "OPENROUTER_API_KEY"
        },
        {
            id: "ollama",
            label: "Ollama",
            name: "Ollama (on this computer)",
            kind: "openai",
            base: "http://localhost:11434/v1",
            key: false,
            model: "",
            keyAt: "",
            env: ""
        },
        {
            id: "custom",
            label: "Other",
            name: "Another OpenAI-compatible service",
            kind: "openai",
            base: "",
            key: false, // some need one, some don't
            model: "",
            keyAt: "",
            env: ""
        }
    ]
    readonly property var provider: providers.find(p => p.id === Config.ai.provider) ?? providers[0]
    readonly property string model: Config.ai.model || provider.model
    readonly property string base: Config.ai.baseUrl || provider.base
    // provider id -> { saved, env }: whether a key is kept for it
    property var keys: ({})
    readonly property bool hasKey: (keys[provider.id]?.saved ?? false) || (keys[provider.id]?.env ?? false)
    // what's missing before a question can go out ("" = nothing)
    readonly property string missing: provider.id === "custom" && !base ? "base" : provider.key && keys[provider.id] !== undefined && !hasKey ? "key" : !model ? "model" : ""

    // the conversation: role (user | assistant), text, by (the model that answered), note (stopped |
    // declined | error | cut), error (what went wrong)
    property ListModel chat: ListModel {}
    property bool busy: false
    property bool thinking: false // the model is thinking before it writes (no text yet)
    property bool stopped: false
    property string pending: "" // text arrived since the last redraw

    readonly property string stateFile: `${Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"}/mochi-shell/ai-chat.json`

    function send(text: string): void {
        const t = text.trim();
        if (!t || busy)
            return;
        chat.append(entry("user", t));
        ask();
    }

    function entry(role: string, text: string): var {
        return {
            role,
            text,
            by: "",
            note: "",
            error: ""
        };
    }

    // a reply to the conversation so far
    function ask(): void {
        const messages = history();
        if (messages.length === 0)
            return;
        const e = entry("assistant", "");
        e.by = model;
        chat.append(e);
        busy = true;
        thinking = false;
        stopped = false;
        pending = "";
        request = JSON.stringify({
            provider: provider.id,
            kind: provider.kind,
            base,
            model,
            system: Config.ai.system,
            maxTokens: Config.ai.maxTokens,
            messages
        });
        // set right where it starts (a bound command can still hold the old value)
        talk.command = ["python3", "-I", helper, "--chat"];
        talk.stdinEnabled = true;
        talk.running = true;
    }
    property string request: ""

    // what the model gets: text only, turns alternating. A question whose answer was declined or
    // failed is left out with it: sent along with the next one, it got that declined too.
    function history(): var {
        const out = [];
        for (let i = 0; i < chat.count; i++) {
            const m = chat.get(i);
            if (m.role === "assistant" && (!m.text || m.note === "declined" || m.note === "error")) {
                if (out.length && out[out.length - 1].role === "user")
                    out.pop();
                continue;
            }
            const last = out[out.length - 1];
            if (last && last.role === m.role)
                last.text += "\n\n" + m.text;
            else
                out.push({
                    role: m.role,
                    text: m.text
                });
        }
        while (out.length && out[0].role !== "user")
            out.shift();
        return out;
    }

    function stop(): void {
        if (talk.running) {
            stopped = true;
            talk.signal(15);
        }
    }

    // the last answer again (after an error, a refusal or a stop)
    function retry(): void {
        if (busy || chat.count === 0)
            return;
        if (chat.get(chat.count - 1).role === "assistant")
            chat.remove(chat.count - 1);
        ask();
    }

    function newChat(): void {
        stop();
        chat.clear();
        save();
    }

    function copy(i: int): void {
        Quickshell.clipboardText = chat.get(i)?.text ?? "";
    }

    function flush(): void {
        if (!pending || chat.count === 0)
            return;
        const i = chat.count - 1;
        chat.setProperty(i, "text", chat.get(i).text + pending);
        pending = "";
        // over once the words are drawn, not when they arrive: in between (up to a redraw) the
        // "Thinking..." label went away on its own and the waiting dots sat there without it
        thinking = false;
    }

    function line(data: string): void {
        let ev = null;
        try {
            ev = JSON.parse(data);
        } catch (e) {
            return;
        }
        const i = chat.count - 1;
        if (i < 0)
            return; // a new chat was started while it answered
        switch (ev.t) {
        case "model":
            if (ev.model)
                chat.setProperty(i, "by", ev.model);
            break;
        case "thinking":
            thinking = true;
            break;
        case "text":
            pending += ev.text;
            if (!redraw.running)
                redraw.start();
            break;
        case "done":
            flush();
            // a refusal's partial answer isn't an answer: it's dropped
            if (ev.stop === "refusal") {
                chat.setProperty(i, "text", "");
                chat.setProperty(i, "note", "declined");
            } else if (["max_tokens", "length", "MAX_TOKENS"].includes(ev.stop)) {
                chat.setProperty(i, "note", "cut");
            }
            break;
        case "error":
            flush();
            chat.setProperty(i, "note", "error");
            chat.setProperty(i, "error", ev.message ?? "");
            break;
        }
    }

    // deltas come many times a second: the answer is redrawn a few times a second instead
    Timer {
        id: redraw

        interval: 60
        onTriggered: root.flush()
    }

    Process {
        id: talk

        stdout: SplitParser {
            onRead: data => root.line(data)
        }
        stderr: StdioCollector {
            id: talkErr
        }
        onStarted: {
            talk.write(root.request);
            talk.stdinEnabled = false; // closes it: the helper reads to the end
            root.request = "";
        }
        onExited: {
            root.flush();
            root.busy = false;
            root.thinking = false;
            const i = root.chat.count - 1;
            if (i >= 0 && root.chat.get(i).role === "assistant" && !root.chat.get(i).note) {
                if (root.stopped)
                    root.chat.setProperty(i, "note", "stopped");
                else if (!root.chat.get(i).text) {
                    root.chat.setProperty(i, "note", "error");
                    root.chat.setProperty(i, "error", talkErr.text.trim().split("\n").slice(-1)[0] || "No answer came back");
                }
            }
            root.save();
        }
    }

    // --- keys ---

    function checkKey(id: string): void {
        if (keyCheck.running)
            return;
        keyCheck.who = id;
        keyCheck.command = ["python3", "-I", helper, "--has-key", id];
        keyCheck.running = true;
    }

    property string keyNote: "" // what happened to the last key saved
    function saveKey(id: string, key: string): void {
        if (!key.trim())
            return;
        keySave.who = id;
        keySave.environment = {
            MOCHI_AI_KEY: key.trim()
        };
        keySave.command = ["python3", "-I", helper, "--save-key", id];
        keySave.running = true;
    }

    function forgetKey(id: string): void {
        keySave.who = id;
        keySave.command = ["python3", "-I", helper, "--forget-key", id];
        keySave.running = true;
    }

    function setKey(id: string, saved: bool, env: bool): void {
        const next = Object.assign({}, keys);
        next[id] = {
            saved,
            env
        };
        keys = next;
    }

    Process {
        id: keyCheck

        property string who
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const r = JSON.parse(text);
                    root.setKey(keyCheck.who, r.saved, r.env);
                } catch (e) {}
            }
        }
    }

    Process {
        id: keySave

        property string who
        stdout: StdioCollector {
            onStreamFinished: {
                let r = null;
                try {
                    r = JSON.parse(text);
                } catch (e) {}
                root.keyNote = !r?.ok ? (r?.error ?? "Couldn't save the key") : r.where === "keyring" ? "Saved in your keyring" : r.where === "file" ? "Saved in a private file (no keyring here)" : "";
                root.checkKey(keySave.who);
            }
        }
        // the key stays in memory no longer than it takes to save it
        onExited: keySave.environment = ({})
    }

    // --- the provider's models ---

    property var models: [] // [{ id, name }]
    property bool modelsLoading: false
    property string modelsError: ""
    property string modelsFor: "" // provider + address they were listed for

    function fetchModels(): void {
        if (lister.running)
            return;
        modelsLoading = true;
        modelsError = "";
        lister.what = `${provider.id}|${base}`;
        lister.request = JSON.stringify({
            provider: provider.id,
            kind: provider.kind,
            base
        });
        lister.command = ["python3", "-I", helper, "--models"];
        lister.stdinEnabled = true;
        lister.running = true;
    }

    Process {
        id: lister

        property string what
        property string request
        onStarted: {
            lister.write(lister.request);
            lister.stdinEnabled = false;
        }
        stdout: StdioCollector {
            onStreamFinished: {
                root.modelsLoading = false;
                let r = null;
                try {
                    r = JSON.parse(text);
                } catch (e) {}
                if (r?.ok) {
                    root.models = r.models;
                    root.modelsFor = lister.what;
                } else {
                    root.models = [];
                    root.modelsError = r?.error ?? "No answer from the helper";
                }
            }
        }
    }

    // --- the saved conversation ---

    function save(): void {
        if (!Config.ai.keepChat || !restored)
            return;
        const out = [];
        for (let i = 0; i < chat.count; i++) {
            const m = chat.get(i);
            out.push({
                role: m.role,
                text: m.text,
                by: m.by,
                note: m.note,
                error: m.error
            });
        }
        store.setText(JSON.stringify(out));
    }

    property bool restored: false

    FileView {
        id: store

        path: root.stateFile
        printErrors: false
        onLoaded: {
            if (!root.restored && Config.ai.keepChat) {
                try {
                    for (const m of JSON.parse(text()))
                        root.chat.append(Object.assign(root.entry(m.role ?? "user", m.text ?? ""), {
                            by: m.by ?? "",
                            note: m.note ?? "",
                            error: m.error ?? ""
                        }));
                } catch (e) {}
            }
            root.restored = true;
        }
        onLoadFailed: root.restored = true
    }

    // keeping it turned off: the saved one goes
    Connections {
        target: Config.ai

        function onKeepChatChanged(): void {
            if (Config.ai.keepChat)
                root.save();
            else
                store.setText("[]");
        }
    }
}
