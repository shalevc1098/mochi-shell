pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Polkit
import qs.config

// mochi as the polkit agent: when an app needs admin rights, the password prompt is a mochi
// dialog (modules/polkit). Only one agent can be registered, so with polkit-gnome or similar
// running, that one keeps answering and `registered` stays false.
Singleton {
    id: root

    readonly property var agent: loader.item
    readonly property bool registered: agent?.isRegistered ?? false
    readonly property var flow: agent?.flow ?? null
    // the last password was wrong (polkit starts a new attempt right away)
    property bool failed: false
    // a password was sent and polkit hasn't answered yet
    property bool checking: false
    property bool switching: false
    // the request that just ended, so closing its dialog doesn't try to cancel it
    property var ended: null
    // what the request is about, kept for the whole request: while a password is checked the flow
    // reads empty for a moment, which blanked these lines in the dialog
    property string actionId: ""
    property string message: ""

    onFlowChanged: {
        remember();
        // the request is gone without a word (the app that asked gave up waiting): close its dialog,
        // which otherwise stayed up and ignored Enter
        if (!flow)
            root.closeDialog();
    }

    function closeDialog(): void {
        checking = false;
        if (Ui.panel === "polkit")
            Ui.close();
    }

    function remember(): void {
        if (flow?.actionId)
            actionId = flow.actionId;
        if (flow?.message)
            message = flow.message;
    }

    function submit(password: string): void {
        if (!flow || checking || !flow.isResponseRequired)
            return;
        checking = true;
        failed = false;
        flow.submit(password);
    }

    function cancel(): void {
        const f = flow;
        if (f && f !== ended && !f.isCompleted)
            f.cancelAuthenticationRequest();
    }

    // when polkit offers several people who may approve (root and you, say), pick you
    function pickSelf(): void {
        const ids = flow?.identities ?? [];
        if (ids.length < 2)
            return;
        const me = Quickshell.env("USER");
        const self = ids.find(i => !i.isGroup && i.string === me);
        if (!self || self === flow.selectedIdentity)
            return;
        // switching restarts the attempt, which polkit reports as a failure: ignore that one
        switching = true;
        flow.selectedIdentity = self;
        switching = false;
    }

    Loader {
        id: loader

        // (before the settings are read it would register even when turned off, in the way of another)
        active: Config.ready && Config.polkit.enabled
        sourceComponent: PolkitAgent {}
    }

    Connections {
        target: root.agent

        function onAuthenticationRequestStarted(): void {
            root.ended = null;
            root.actionId = "";
            root.message = "";
            root.remember();
            root.failed = false;
            root.checking = false;
            root.pickSelf();
            Ui.open("polkit", Ui.focusedScreen());
        }
    }

    Connections {
        target: root.flow

        function onAuthenticationFailed(): void {
            if (root.switching)
                return;
            root.checking = false;
            root.failed = true;
        }
        function onIsResponseRequiredChanged(): void {
            if (root.flow?.isResponseRequired)
                root.checking = false;
        }
        function onAuthenticationSucceeded(): void {
            root.ended = root.flow;
            root.checking = false;
            if (Ui.panel === "polkit")
                Ui.close();
        }
        function onIsCompletedChanged(): void {
            if (root.flow?.isCompleted) {
                root.ended = root.flow;
                root.closeDialog();
            }
        }
        function onAuthenticationRequestCancelled(): void {
            root.ended = root.flow;
            root.checking = false;
            if (Ui.panel === "polkit")
                Ui.close();
        }
    }
}
