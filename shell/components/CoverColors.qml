import QtQuick
import qs.config
import qs.theme

// The song's colors, read from a cover picture already on screen (`image`): its most common
// lively hue at the theme's own lightness for each role, so the player keeps the theme's
// contrast. A black and white cover gives greys; no cover or `media.coverColors` off, the theme's
// primary roles.
// Quickshell's ColorQuantizer only reads local files and players hand over web addresses, so
// the picture is drawn small on a canvas and its pixels read there (no file). A canvas draws a
// picture from its own copy, not the Image's: a cover it hadn't loaded yet drew nothing and read
// as no cover, so it loads each one (`loadImage`), reads it once that's in, and lets it go. It
// starts as soon as the song changes, beside the Image's own download: waiting for that put a
// second's delay before the colors changed.
Canvas {
    id: root

    property Image image
    property bool active: Config.media.coverColors
    // off while a panel opens: a cover read when it opens (a closed panel isn't drawn, so it isn't
    // read until then) changed color in front of you
    property bool animate: true

    property bool found: false
    property bool grey: false // a black and white cover: no hue to take
    property real hue: 0
    property real saturation: 0

    readonly property bool use: active && found
    // the first colors read land at once: fading in from the theme's showed while a panel opened
    property bool primed: false
    readonly property string src: active && image ? String(image.source ?? "") : ""
    property bool reading: false
    // the cover still loading or being read, for a panel that waits for its content
    readonly property bool busy: active && image !== null && (image.status === Image.Loading || reading)

    // Each role's lightness is the one DMS's player shows (dark: the play button 0.40 under a 0.90
    // icon, the buttons beside it 0.28, the wave 0.62; light themes mirror them), and it takes a
    // scaled share of the cover's own saturation, so a muted cover stays muted and a vivid one tints
    // clearly (the theme's lightness with a saturation floor made bright, loud buttons).
    function tone(dark: real, light: real, share: real, most: real): color {
        return Qt.hsla(hue, grey ? 0 : Math.min(most, saturation * share), Colors.dark ? dark : light, 1);
    }

    property color accent: use ? tone(0.62, 0.40, 0.7, 0.75) : Colors.primary
    property color accentContent: use ? tone(0.15, 0.97, 0.5, 0.5) : Colors.primaryContent
    property color accentContainer: use ? tone(0.40, 0.84, 0.5, 0.45) : Colors.primaryContainer
    property color accentContainerContent: use ? tone(0.90, 0.15, 2, 0.6) : Colors.primaryContainerContent
    // a quiet container of the cover's hue, for the buttons beside the main one
    property color accentSoft: use ? tone(0.28, 0.90, 0.35, 0.3) : Colors.secondaryContainer
    property color accentSoftContent: use ? tone(0.90, 0.20, 2, 0.6) : Colors.secondaryContainerContent

    Behavior on accent {
        enabled: root.primed && root.animate

        CAnim {}
    }
    Behavior on accentContent {
        enabled: root.primed && root.animate

        CAnim {}
    }
    Behavior on accentContainer {
        enabled: root.primed && root.animate

        CAnim {}
    }
    Behavior on accentContainerContent {
        enabled: root.primed && root.animate

        CAnim {}
    }
    Behavior on accentSoft {
        enabled: root.primed && root.animate

        CAnim {}
    }
    Behavior on accentSoftContent {
        enabled: root.primed && root.animate

        CAnim {}
    }

    // hue buckets weighted by how colorful each pixel is; the heaviest bucket and its two
    // neighbours give the hue, so a cover's big color wins over a small bright spot
    function read(data: var): void {
        const n = 24;
        const w = new Array(n).fill(0), x = new Array(n).fill(0), y = new Array(n).fill(0), s = new Array(n).fill(0);
        let vivid = 0, count = 0;
        for (let i = 0; i < data.length; i += 4) {
            if (data[i + 3] < 128)
                continue;
            count++;
            const r = data[i] / 255, g = data[i + 1] / 255, b = data[i + 2] / 255;
            const max = Math.max(r, g, b), min = Math.min(r, g, b), c = max - min;
            if (c < 0.06)
                continue;
            let h = max === r ? (g - b) / c : max === g ? (b - r) / c + 2 : (r - g) / c + 4;
            h = ((h * 60) % 360 + 360) % 360;
            const l = (max + min) / 2;
            const k = Math.floor(h / (360 / n)) % n;
            w[k] += c;
            x[k] += c * Math.cos(h * Math.PI / 180);
            y[k] += c * Math.sin(h * Math.PI / 180);
            s[k] += c * c / (1 - Math.abs(2 * l - 1) || 1);
            vivid++;
        }
        if (count === 0) {
            found = false;
            primed = true;
            return;
        }
        // hardly any color: a black and white cover gets greys, not the theme's color (an average
        // over the whole cover called one with a few teal touches grey, and a cutoff at 0.15
        // called a sepia photo grey; JPEG noise in a grey cover stays well under 0.06)
        if (vivid / count < 0.04) {
            grey = true;
            found = true;
            primed = true;
            return;
        }
        let best = 0, bestW = -1;
        for (let k = 0; k < n; k++) {
            const sum = w[k] + w[(k + 1) % n] + w[(k + n - 1) % n];
            if (sum > bestW) {
                bestW = sum;
                best = k;
            }
        }
        let sw = 0, sx = 0, sy = 0, ss = 0;
        for (const k of [(best + n - 1) % n, best, (best + 1) % n]) {
            sw += w[k];
            sx += x[k];
            sy += y[k];
            ss += s[k];
        }
        hue = ((Math.atan2(sy, sx) * 180 / Math.PI + 360) % 360) / 360;
        saturation = ss / sw;
        grey = false;
        found = true;
        primed = true;
    }

    function sample(): void {
        if (!src) {
            reading = false;
            found = false; // no cover: the theme's colors
            return;
        }
        reading = true;
        if (isImageLoaded(src))
            requestPaint();
        else
            loadImage(src); // onImageLoaded paints
    }

    width: 32
    height: 32
    opacity: 0
    enabled: false

    onImageLoaded: if (src && isImageLoaded(src))
        requestPaint()
    // a canvas in a hidden window can drop a paint it was asked for: ask again once it can draw
    onAvailableChanged: if (available && reading)
        sample()
    onPaint: {
        const s = src;
        if (!s || !isImageLoaded(s))
            return;
        const ctx = getContext("2d");
        ctx.clearRect(0, 0, width, height);
        ctx.drawImage(s, 0, 0, width, height);
        read(ctx.getImageData(0, 0, width, height).data);
        unloadImage(s); // the full-size copy isn't needed once read
        reading = false;
    }
    onSrcChanged: sample()
    Component.onCompleted: sample()

    Connections {
        target: root.image

        // a cover that can't be had: the theme's colors, and nothing to wait for
        function onStatusChanged(): void {
            if (root.image.status === Image.Error) {
                root.reading = false;
                root.found = false;
            }
        }
    }
}
