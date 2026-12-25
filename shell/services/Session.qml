pragma Singleton

import QtQuick
import Quickshell
import qs.config

Singleton {
    id: root

    function run(cmd: string): void {
        if (cmd)
            Quickshell.execDetached(["sh", "-c", cmd]);
    }

    // both wait for the panel to finish closing, or it would flash on screen after unlock / resume
    // Wrap a long-running helper so it ends with mochi. Quickshell leaves children running when it
    // is killed, which would keep night light, a recording or a monitor going forever.
    function tied(args: var): var {
        return ["sh", "-c", 'if command -v setpriv >/dev/null 2>&1; then exec setpriv --pdeathsig TERM -- "$@"; else exec "$@"; fi', "sh", ...args];
    }

    function lock(): void {
        Ui.afterClose(() => {
            if (Config.session.lock.trim() === "mochi")
                Lock.lock();
            else
                run(Config.session.lock);
        });
    }

    function suspend(): void {
        Ui.afterClose(() => run(Config.session.suspend));
    }

    // Sleep once the lock is up: asleep before that, the desktop shows for a moment on waking. A
    // lock command of your own doesn't say when it is, so it gets a moment.
    function lockAndSuspend(): void {
        lock();
        Ui.afterClose(() => {
            sleepSoon.waited = 0;
            sleepSoon.restart();
        });
    }
    Timer {
        id: sleepSoon

        property int waited: 0

        interval: 100
        repeat: true
        onTriggered: {
            waited += interval;
            const own = Config.session.lock.trim() === "mochi";
            if (own ? !Lock.secure && waited < 4000 : waited < 1500)
                return;
            stop();
            root.run(Config.session.suspend);
        }
    }

    function logout(): void {
        Ui.close();
        if (Config.session.logout)
            run(Config.session.logout);
        else
            Hypr.exit();
    }

    function reboot(): void {
        Ui.close();
        run(Config.session.reboot);
    }

    function poweroff(): void {
        Ui.close();
        run(Config.session.poweroff);
    }

    // restart into the firmware (UEFI) setup
    function firmware(): void {
        Ui.close();
        run(Config.session.firmware);
    }
}
