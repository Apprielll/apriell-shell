import QtQuick
import Quickshell
pragma Singleton

Singleton {
    readonly property color retroBackground: "#2e2d2a"
    readonly property color retroPanel: "#2e2d2a"
    readonly property color retroDesktop: "#55534e"
    readonly property color retroText: "#dedbd2"
    readonly property color retroSecondary: "#9a978f"
    readonly property color retroMuted: "#6a675f"
    readonly property color retroHighlight: "#dedbd2"
    readonly property color retroAlert: "#e07070"
    readonly property color retroInverse: "#3a3935"
    readonly property color retroShadow: "#dedbd2"
    readonly property color retroDivider: "#403e3b"
    readonly property color retroInputFocus: "#3a3935"
    readonly property string retroFontFamily: pixelifyFont.status === FontLoader.Ready ? pixelifyFont.name : "JetBrains Mono"
    readonly property int retroFontSize: 13
    readonly property int retroBarHeight: 30
    readonly property int retroControlHeight: 24
    readonly property int retroPanelOutline: 2
    readonly property int retroShadowOffset: 3
    readonly property int retroHoverDuration: 150
    readonly property int retroRowDuration: 120
    readonly property int retroPanelDuration: 160

    FontLoader {
        id: pixelifyFont
        source: Qt.resolvedUrl("../assets/fonts/PixelifySans[wght].ttf")
    }
}
