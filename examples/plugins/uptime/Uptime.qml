import QtQuick
import Quickshell.Io

// Reads how long the computer has been on, once a minute. A plain QML file next to the plugin's
// widgets: they use it by its file name.
Item {
    id: root

    property real seconds: 0

    function format(long: bool): string {
        const m = Math.floor(seconds / 60) % 60;
        const h = Math.floor(seconds / 3600) % 24;
        const d = Math.floor(seconds / 86400);
        const unit = (n, one) => `${n} ${one}${n === 1 ? "" : "s"}`;
        if (long)
            return [d ? unit(d, "day") : "", h ? unit(h, "hour") : "", unit(m, "minute")].filter(s => s).join(", ");
        return [d ? `${d}d` : "", h || d ? `${h}h` : "", `${m}m`].filter(s => s).join(" ");
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: file.reload()
    }

    FileView {
        id: file

        path: "/proc/uptime"
        onLoaded: root.seconds = parseFloat(text())
    }
}
