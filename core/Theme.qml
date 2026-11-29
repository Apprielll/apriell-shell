import QtQuick
import Quickshell
pragma Singleton

Singleton {
    readonly property color bg: Qt.rgba(10 / 255, 10 / 255, 10 / 255, 0.88)
    readonly property color solid: "#0a0a0a"
    readonly property color pill: Qt.rgba(1, 1, 1, 0.06)
    readonly property color hover: Qt.rgba(1, 1, 1, 0.14)
    readonly property color border: Qt.rgba(1, 1, 1, 0.12)
    readonly property color text: "#e8e8e8"
    readonly property color sub: "#8f8f8f"
    readonly property color hi: "#ffffff"
    readonly property color red: "#ff5d5d"
    readonly property string fontFamily: "JetBrains Mono"
    readonly property int fontSize: 12
}
