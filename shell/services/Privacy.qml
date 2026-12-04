pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

// What is watching or listening right now: microphone, camera, screen sharing, recording.
Singleton {
    id: root

    function cls(n: var): string {
        return n?.properties?.["media.class"] ?? "";
    }
    function nodeName(n: var): string {
        return n?.properties?.["node.name"] ?? n?.name ?? "";
    }
    function appName(n: var): string {
        return n?.properties?.["application.name"] ?? n?.description ?? nodeName(n);
    }

    // Links into or out of an app, and nodes without audio (cameras, screen casts). A link's state
    // and a node's properties stay empty until the tracker below binds them.
    readonly property var appLinks: Pipewire.linkGroups.values.filter(g => g.source && g.target && (g.source.isStream || g.target.isStream))
    readonly property var videoNodes: Pipewire.nodes.values.filter(n => !n.audio && !n.isStream)
    readonly property var active: appLinks.filter(g => g.state === PwLinkState.Active)
    readonly property var micApps: active.filter(g => g.target.isStream && !g.source.isStream && !g.source.isSink && cls(g.source) === "Audio/Source").map(g => appName(g.target))
    readonly property var camApps: active.filter(g => cls(g.source) === "Video/Source" && nodeName(g.source).startsWith("v4l2")).map(g => appName(g.target))
    readonly property bool sharing: videoNodes.some(n => cls(n) === "Video/Source" && !nodeName(n).startsWith("v4l2") && !nodeName(n).startsWith("libcamera"))
    readonly property bool mic: micApps.length > 0
    readonly property bool camera: camApps.length > 0
    readonly property bool recording: Tools.recording
    readonly property bool any: mic || camera || sharing || recording
    readonly property string summary: [mic ? `Microphone: ${[...new Set(micApps)].join(", ")}` : "", camera ? `Camera: ${[...new Set(camApps)].join(", ")}` : "", sharing ? "Screen is being shared" : "", recording ? "Recording the screen" : ""].filter(s => s).join("\n")

    PwObjectTracker {
        objects: [...root.appLinks, ...root.appLinks.map(g => g.source), ...root.appLinks.map(g => g.target), ...root.videoNodes]
    }
}
