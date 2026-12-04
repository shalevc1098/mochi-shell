pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.config

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property bool ready: (sink?.ready ?? false) && !!sink?.audio

    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property bool muted: sink?.audio?.muted ?? false
    readonly property real micVolume: source?.audio?.volume ?? 0
    readonly property bool micMuted: source?.audio?.muted ?? false

    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream && n.audio)
    readonly property var sources: Pipewire.nodes.values.filter(n => !n.isSink && !n.isStream && n.audio && !(n.name ?? "").endsWith(".monitor"))

    // apps currently playing sound
    // apps playing sound. Quickshell counts a playback stream as a sink (a recording one isn't), and
    // its properties stay empty until the tracker below binds it, so they can't be the filter.
    readonly property var streams: Pipewire.nodes.values.filter(n => n.isStream && n.isSink && n.audio)

    readonly property string icon: muted ? "volume_off" : volume <= 0.001 ? "volume_mute" : volume < 0.5 ? "volume_down" : "volume_up"
    readonly property string micIcon: micMuted ? "mic_off" : "mic"

    function nodeName(n: var): string {
        return n?.nickname || n?.description || n?.name || "Unknown";
    }

    function setVolume(v: real): void {
        if (!sink?.audio)
            return;
        sink.audio.muted = false;
        sink.audio.volume = Math.max(0, Math.min(Config.audio.maxVolume, v));
    }

    function step(dir: int): void {
        setVolume(volume + dir * Config.audio.step);
    }

    function toggleMute(): void {
        if (sink?.audio)
            sink.audio.muted = !sink.audio.muted;
    }

    function setMicVolume(v: real): void {
        if (!source?.audio)
            return;
        source.audio.muted = false;
        source.audio.volume = Math.max(0, Math.min(1, v));
    }

    function toggleMicMute(): void {
        if (source?.audio)
            source.audio.muted = !source.audio.muted;
    }

    function setSink(n: var): void {
        Pipewire.preferredDefaultAudioSink = n;
    }

    function setSource(n: var): void {
        Pipewire.preferredDefaultAudioSource = n;
    }

    PwObjectTracker {
        objects: [root.sink, root.source, ...root.streams].filter(n => n)
    }
}
