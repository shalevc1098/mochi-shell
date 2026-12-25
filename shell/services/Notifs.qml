pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Notifications
import qs.config

// Notification daemon. Every notification is wrapped in an item that remembers its content
// after the app closes it, so cards can animate out instead of blanking.
Singleton {
    id: root

    property list<QtObject> list: []
    readonly property var popups: list.filter(n => n.popup)
    readonly property int count: list.length
    // notifications that arrived since the notification panel was last opened (each one is marked,
    // so dismissing or removing one also takes it off the count)
    readonly property int unread: list.filter(i => i.fresh).length
    property string popupScreen: ""
    readonly property bool dnd: Config.notifications.dnd || Rules.dnd // or while a rule says so

    // apps that have sent notifications (history) or have a rule, for the settings page
    readonly property var knownApps: {
        const names = {};
        for (const i of list)
            names[i.appName.toLowerCase()] = i.appName;
        for (const k of Object.keys(Config.notifications.rules ?? {}))
            if (!names[k])
                names[k] = k;
        return Object.values(names).sort((a, b) => a.localeCompare(b));
    }

    // case-insensitive: Settings stores lowercase names, a hand-edited config may not
    function ruleFor(app: string): string {
        const want = String(app ?? "").trim().toLowerCase();
        const rules = Config.notifications.rules ?? {};
        for (const k in rules)
            if (k.trim().toLowerCase() === want)
                return rules[k];
        return "normal";
    }

    function setRule(app: string, rule: string): void {
        const key = String(app ?? "").trim().toLowerCase();
        if (!key)
            return;
        const rules = Object.assign({}, Config.notifications.rules ?? {});
        for (const k in rules) // any spelling of this app's name (a hand-edited "Discord")
            if (k.trim().toLowerCase() === key)
                delete rules[k];
        if (rule !== "normal")
            rules[key] = rule;
        Config.notifications.rules = rules;
    }

    // returns the item (null when muted), so mochi can take its own message away later
    function add(n: var, fake: var, quiet: bool): var {
        const rule = ruleFor(n?.appName ?? fake?.appName ?? "");
        if (rule === "mute") {
            n?.dismiss();
            return null;
        }
        const hush = dnd || rule === "quiet";
        const existing = n ? list.find(i => i.notification === n) : null;
        if (existing) {
            existing.time = new Date();
            if (!quiet && Ui.panel !== "notifications")
                existing.fresh = true;
            existing.popup = !quiet && (!hush || existing.critical);
            existing.restart();
            return existing;
        }
        const item = itemComponent.createObject(root, {
            notification: n,
            fake: fake ?? null
        });
        item.popup = !quiet && (!hush || item.critical);
        if (fake?.time)
            item.time = new Date(fake.time);
        list = [...list, item];
        if (!quiet) {
            popupScreen = Hyprland.focusedMonitor?.name ?? "";
            item.fresh = Ui.panel !== "notifications";
        }
        return item;
    }

    readonly property string stateFile: `${Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state"}/mochi-shell/notifications.json`
    property bool restored: false

    onListChanged: if (restored && Config.notifications.persist)
        saveTimer.restart()

    Timer {
        id: saveTimer

        interval: 1000
        onTriggered: root.save()
    }
    // what's still waiting to be saved, as mochi quits
    function flush(): void {
        if (!saveTimer.running)
            return;
        saveTimer.stop();
        store.blockWrites = true;
        save();
        store.blockWrites = false;
    }
    function save(): void {
        store.setText(JSON.stringify(root.list.slice(-60).map(n => ({
                    summary: n.summary,
                    body: n.body,
                    appName: n.appName,
                    appIcon: n.appIcon,
                    image: n.image.startsWith("/") || n.image.startsWith("file:") ? n.image : "",
                    urgency: n.urgency,
                    time: n.time.getTime()
                }))))
    }

    FileView {
        id: store

        path: root.stateFile
        printErrors: false
        blockLoading: !Config.notifications.persist
        onLoaded: {
            // with history keeping off, an old saved history isn't brought back
            if (!root.restored && Config.notifications.persist) {
                try {
                    for (const n of JSON.parse(store.text()))
                        root.add(null, n, true);
                } catch (e) {}
            }
            root.restored = true;
            root.adoptTracked();
        }
        onLoadFailed: {
            root.restored = true;
            root.adoptTracked();
        }
    }

    function remove(item: var): void {
        list = list.filter(i => i !== item);
        item.destroy(3000);
    }

    function clear(): void {
        for (const i of list.slice())
            i.dismiss();
    }

    function clearApp(appName: string): void {
        for (const i of list.filter(i => i.appName === appName))
            i.dismiss();
    }

    // a reply box has the keyboard (the popups take keyboard focus only then)
    readonly property bool replying: list.some(i => i.replying)

    function toggleDnd(): void {
        Config.notifications.dnd = !Config.notifications.dnd;
    }

    // mochi's own messages; shown even when another app is the system's notification server
    function notify(appName: string, appIcon: string, summary: string, body: string): void {
        add(null, {
            summary,
            body,
            appName,
            appIcon
        }, false);
    }

    // config.json stopped parsing (or parses again): say so, since changes aren't saved meanwhile
    Connections {
        target: Config

        function onBrokenChanged(): void {
            if (Config.broken)
                root.notify("mochi-shell", "symbol:error", "Your settings file has an error", `${Config.path} doesn't read as JSON (a typo?). mochi keeps your last working settings and saves nothing until it's fixed.`);
            else
                root.notify("mochi-shell", "symbol:check_circle", "Settings file fixed", "Changes are saved again.");
        }
    }

    function test(summary: string, body: string): void {
        add(null, {
            summary: summary || "Hello from mochi",
            body: body || "This is a test notification. It bounces in, and you can swipe it away.",
            appName: "mochi-shell",
            appIcon: "dialog-information"
        }, false);
    }

    Connections {
        target: Ui

        function onPanelChanged(): void {
            if (Ui.panel === "notifications")
                for (const i of root.list)
                    i.fresh = false;
        }
    }

    NotificationServer {
        id: server

        keepOnReload: true
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        bodyHyperlinksSupported: true
        imageSupported: true
        persistenceSupported: true
        inlineReplySupported: true

        onNotification: n => {
            n.tracked = true;
            root.add(n, null, false);
        }
    }

    // Notifications the server still holds after a reload are usually already in the restored
    // history: link them to their entry (so actions keep working) instead of adding a copy.
    function adoptTracked(): void {
        for (const n of server.trackedNotifications.values) {
            if (list.some(i => i.notification === n))
                continue;
            const twin = list.find(i => !i.notification && i.summary === (n.summary ?? "") && i.body === (n.body ?? "") && i.appName === (n.appName || "Notification"));
            if (twin)
                twin.notification = n;
            else
                add(n, null, true);
        }
    }

    Component.onCompleted: if (!Config.notifications.persist || restored)
        adoptTracked()

    Component {
        id: itemComponent

        QtObject {
            id: item

            property Notification notification
            property var fake: null
            property var frozen: null
            property date time: new Date()
            property bool popup: false
            property bool hovered: false
            property bool fresh: false // not seen in the notification panel yet
            property bool replying: false // its reply box is open (holds the popup's timer)

            readonly property var source: frozen ?? notification ?? fake ?? ({})
            readonly property string summary: source.summary ?? ""
            readonly property string body: source.body ?? ""
            readonly property string appName: source.appName || "Notification"
            readonly property string appIcon: source.appIcon ?? ""
            readonly property string image: source.image ?? ""
            readonly property int urgency: source.urgency ?? NotificationUrgency.Normal
            readonly property bool critical: urgency === NotificationUrgency.Critical
            readonly property var actions: (source.actions ?? []).filter(a => a.identifier !== "default")
            readonly property var defaultAction: (source.actions ?? []).find(a => a.identifier === "default") ?? null
            // chat apps can take an answer right in the notification
            readonly property bool canReply: notification?.hasInlineReply ?? false
            readonly property string replyPlaceholder: notification?.inlineReplyPlaceholder || "Reply"
            readonly property int timeout: {
                if (critical)
                    return 0;
                // Quickshell passes the app's value on as it came, in ms (its docs say seconds):
                // read as seconds, a 5 s popup stayed up for 83 minutes. Under 100 is taken as
                // seconds, in case it's ever converted.
                const t = notification?.expireTimeout ?? -1;
                return t <= 0 ? Config.notifications.timeout : t < 100 ? t * 1000 : t;
            }

            // share of the popup's time left; hovering pauses it, and it picks up where it stopped
            property real progress: 1
            property double runStart: 0
            readonly property bool counting: popup && timeout > 0 && !hovered && !replying

            onCountingChanged: {
                if (counting) {
                    runStart = Date.now();
                    expire.interval = Math.max(1, timeout * progress);
                    expire.restart();
                } else if (runStart > 0) {
                    progress = Math.max(0, progress - (Date.now() - runStart) / timeout);
                    runStart = 0;
                    expire.stop();
                }
            }

            readonly property Timer expire: Timer {
                onTriggered: {
                    item.progress = 0;
                    item.runStart = 0;
                    item.popup = false;
                }
            }

            readonly property Connections watcher: Connections {
                target: item.notification

                function onClosed(): void {
                    item.freeze();
                    root.remove(item);
                }
            }

            function freeze(): void {
                const n = notification;
                if (!n)
                    return;
                frozen = {
                    summary: n.summary,
                    body: n.body,
                    appName: n.appName,
                    appIcon: n.appIcon,
                    image: n.image,
                    urgency: n.urgency,
                    actions: []
                };
            }

            function restart(): void {
                progress = 1;
                if (counting) {
                    runStart = Date.now();
                    expire.interval = Math.max(1, timeout);
                    expire.restart();
                }
            }

            // Hide the popup but keep it in the history.
            function hide(): void {
                popup = false;
            }

            function dismiss(): void {
                if (notification)
                    notification.dismiss();
                else
                    root.remove(item);
            }

            function reply(text: string): void {
                replying = false;
                if (!notification || !text)
                    return;
                notification.sendInlineReply(text);
                if (!notification.resident)
                    dismiss();
            }

            function invoke(action: var): void {
                if (!action)
                    return;
                // Quickshell dismisses a non-resident notification itself once an action runs
                // (closing it again here logged "Cannot close destroyed notification"); mochi's
                // own (fake) ones close here
                action.invoke();
                if (!notification)
                    dismiss();
            }
        }
    }
}
