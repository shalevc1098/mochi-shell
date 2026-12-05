pragma ComponentBehavior: Bound

import QtQuick
import qs.theme

// Renders one desktop widget from its config object (`widget.type` + options). Used by the
// widgets' own windows and by the arranging overlay. `shown` is false when the widget has
// nothing to show (no music playing...), unless `editing` asks to see it anyway.
Item {
    id: view

    required property var widget
    property bool editing: false
    readonly property bool shown: body.item?.shown ?? true

    implicitWidth: body.implicitWidth
    implicitHeight: body.implicitHeight

    Loader {
        id: body

        sourceComponent: {
            switch (view.widget.type) {
            case "clock":
                return clockC;
            case "glance":
                return glanceC;
            case "weather":
                return weatherC;
            case "calendar":
                return calendarC;
            case "media":
                return mediaC;
            case "sysmon":
                return sysmonC;
            case "photo":
                return photoC;
            case "note":
                return noteC;
            case "countdown":
                return countdownC;
            case "visualizer":
                return visualizerC;
            case "todo":
                return todoC;
            }
            return String(view.widget.type ?? "").startsWith("plugin:") ? pluginC : null;
        }
    }

    Component {
        id: clockC

        WClock {
            widget: view.widget
        }
    }
    Component {
        id: glanceC

        WGlance {
            widget: view.widget
        }
    }
    Component {
        id: weatherC

        WWeather {
            widget: view.widget
        }
    }
    Component {
        id: calendarC

        WCalendar {
            widget: view.widget
        }
    }
    Component {
        id: mediaC

        WMedia {
            widget: view.widget
            editing: view.editing
        }
    }
    Component {
        id: sysmonC

        WSysmon {
            widget: view.widget
        }
    }
    Component {
        id: photoC

        WPhoto {
            widget: view.widget
        }
    }
    Component {
        id: noteC

        WNote {
            widget: view.widget
        }
    }
    Component {
        id: countdownC

        WCountdown {
            widget: view.widget
        }
    }
    Component {
        id: todoC

        WTodo {
            widget: view.widget
        }
    }
    Component {
        id: pluginC

        WPlugin {
            widget: view.widget
            editing: view.editing
        }
    }
    Component {
        id: visualizerC

        WVisualizer {
            widget: view.widget
            editing: view.editing
        }
    }
}
