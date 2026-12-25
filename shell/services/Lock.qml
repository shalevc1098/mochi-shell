pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pam
import qs.config

// State of the built-in lock screen and its PAM conversation.
// `preview` shows the same screen in a normal window (no real lock) for trying it out.
Singleton {
    id: root

    property bool locked: false
    property bool secure: false // the lock covers every screen
    property bool preview: false
    readonly property bool showing: locked || preview
    property bool busy: false
    property bool leaving: false // plays the exit animation before unlocking
    property string message: ""
    property bool error: false
    property string pending: ""

    signal failed
    signal succeeded

    function lock(): void {
        // locking again right after an unlock: the unlock's pending finish() would undo this lock
        leave.stop();
        message = "";
        error = false;
        leaving = false;
        locked = true;
    }

    function startPreview(): void {
        message = "Preview: type your password, or press Escape";
        error = false;
        leaving = false;
        preview = true;
    }

    function submit(password: string): void {
        if (busy || password.length === 0)
            return;
        pending = password;
        busy = true;
        error = false;
        message = "";
        pam.start();
    }

    function finish(): void {
        leaving = false;
        locked = false;
        preview = false;
    }

    PamContext {
        id: pam

        config: Config.session.lockPam || "login"

        onResponseRequiredChanged: {
            if (responseRequired) {
                respond(root.pending);
                root.pending = "";
            }
        }
        onPamMessage: {
            if (messageIsError) {
                root.message = message;
                root.error = true;
            }
        }
        onCompleted: result => {
            root.busy = false;
            root.pending = "";
            if (result === PamResult.Success) {
                root.message = "";
                root.leaving = true;
                root.succeeded();
                leave.restart();
            } else {
                root.error = true;
                root.message = result === PamResult.MaxTries ? "Too many attempts, wait a moment" : "That's not it, try again";
                root.failed();
            }
        }
        onError: err => {
            root.busy = false;
            root.pending = "";
            root.error = true;
            root.message = `Couldn't check the password (${PamError.toString(err)})`;
            root.failed();
        }
    }

    Timer {
        id: leave

        interval: 450
        onTriggered: root.finish()
    }
}
