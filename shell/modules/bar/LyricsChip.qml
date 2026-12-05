import QtQuick
import qs.config
import qs.services
import qs.theme
import qs.components

// The lyrics line being sung (synced lyrics only; hidden otherwise). Click opens the player.
Chip {
    id: root

    // looked up while music plays, so the line is there when the song starts
    readonly property bool showing: Config.lyrics.enabled && (Players.active?.isPlaying ?? false)
    onShowingChanged: {
        Lyrics.watchers += showing ? 1 : -1;
        glide();
    }
    Component.onDestruction: if (showing)
        Lyrics.watchers--

    tip: `${Lyrics.player?.trackTitle ?? ""} - ${Lyrics.player?.trackArtist ?? ""}`

    padding: bar.padFor(widgetId, Config.bar.modulePadding, 0)
    available: showing && Lyrics.status === "synced" && !vertical
    active: Ui.isOpen("media", bar.screen?.name)
    onClicked: bar.toggle("media", root)

    ChipLayout {
        id: inner

        chip: root
        spacing: root.bar.gapFor(root.widgetId, Config.bar.iconGap, 0)

        Icon {
            icon: "lyrics"
            size: root.bar.iconFor(root.widgetId)
            color: Colors.primary
        }

        // As wide as the line, up to lyrics.barWidth: a fixed width left a gap after every short
        // line. The width springs to each new line, so the island around it glides, not jumps. A
        // longer line slides along once its start has been read, so its end shows before the next
        // line comes (cut short with "…", the end was never seen).
        Item {
            width: Math.min(Config.lyrics.barWidth, Math.ceil(label.implicitWidth))
            height: label.height
            clip: true

            Behavior on width {
                Anim {}
            }

            MText {
                id: label

                readonly property real over: Math.max(0, Math.ceil(implicitWidth) - Config.lyrics.barWidth)

                text: Lyrics.current < 0 ? "♪" : Lyrics.line || "♪"
                elide: Text.ElideNone
                font.pixelSize: root.bar.textFor(root.widgetId, root.bar.textSmall)
                onTextChanged: root.glide()
                onOverChanged: root.glide()
            }
        }
    }

    function glide(): void {
        glider.stop();
        label.x = 0;
        if (label.over <= 0 || !root.showing)
            return;
        // the time this line is up: a quarter to read its start, half to move. Kept between 1 s
        // (a line sung in a flash still moves visibly) and 8 s (a line before a long instrumental
        // break shouldn't crawl), and the song's own lines decide everything in between.
        const next = Lyrics.lines[Lyrics.current + 1]?.t ?? Lyrics.length;
        const span = Math.min(8, Math.max(1, next - Lyrics.position)) * 1000;
        hold.duration = span / 4;
        slide.duration = Motion.enabled ? span / 2 : 0;
        slide.to = -label.over;
        glider.start();
    }

    SequentialAnimation {
        id: glider

        PauseAnimation {
            id: hold
        }

        Anim {
            id: slide

            target: label
            property: "x"
            kind: "close"
        }
    }
}
