pragma Singleton

import QtQuick
import Quickshell
import qs.config

Singleton {
    id: root

    // `?? new Date()`: while a reload tears this down the clock reads undefined for a moment
    readonly property date now: clock.date ?? new Date()
    readonly property string timeFormat: Config.clock.use24h ? (Config.clock.showSeconds ? "HH:mm:ss" : "HH:mm") : (Config.clock.showSeconds ? "h:mm:ss AP" : "h:mm AP")
    readonly property string time: Qt.formatDateTime(now, timeFormat) ?? ""
    readonly property string date: Qt.formatDateTime(now, Config.clock.dateFormat ?? "") ?? ""

    // a bar clock with its own format that shows seconds ("ss") needs the clock to tick them
    readonly property bool widgetSeconds: Object.values(Config.bar.widgets ?? {}).some(w => /s/.test(w?.timeFormat ?? ""))

    function format(fmt: string): string {
        return Qt.formatDateTime(clock.date, fmt);
    }

    function ago(d: date): string {
        const s = Math.max(0, (clock.date - d) / 1000);
        if (s < 60)
            return "now";
        if (s < 3600)
            return `${Math.floor(s / 60)}m`;
        if (s < 86400)
            return `${Math.floor(s / 3600)}h`;
        return `${Math.floor(s / 86400)}d`;
    }

    SystemClock {
        id: clock

        precision: Config.clock.showSeconds || root.widgetSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }
}
