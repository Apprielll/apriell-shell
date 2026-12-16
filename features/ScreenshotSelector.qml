import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import ".." as Apriell

PanelWindow {
    id: selector

    required property var modelData

    readonly property bool onFocusedScreen: Hyprland.focusedMonitor?.name === modelData.name
    readonly property int itemWidth: 136
    readonly property int panelWidth: Math.min(520, Apriell.Screenshot.monitors.length * itemWidth + 32)

    screen: modelData
    anchors.bottom: true
    margins.bottom: 20
    implicitWidth: panelWidth + Apriell.Theme.retroShadowOffset
    implicitHeight: surface.implicitHeight + Apriell.Theme.retroShadowOffset
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: Apriell.Screenshot.opened && onFocusedScreen
    WlrLayershell.namespace: "apriell-screenshot-selector"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Rectangle {
        x: surface.x + Apriell.Theme.retroShadowOffset
        y: surface.y + Apriell.Theme.retroShadowOffset
        width: surface.width
        height: surface.height
        color: Apriell.Theme.retroShadow
    }

    Rectangle {
        id: surface

        width: selector.panelWidth
        implicitHeight: content.implicitHeight + 24
        height: implicitHeight
        color: Apriell.Theme.retroPanel
        border.color: Apriell.Theme.retroHighlight
        border.width: Apriell.Theme.retroPanelOutline

        Column {
            id: content

            anchors.fill: parent
            anchors.margins: 12
            spacing: 10

            Row {
                width: parent.width
                height: 18
                spacing: 8

                Text {
                    text: "SCREENSHOT"
                    color: Apriell.Theme.retroText
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1
                }

                Text {
                    text: "Choose a monitor"
                    color: Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 10
                }
            }

            Row {
                width: parent.width
                spacing: 6

                Repeater {
                    model: Apriell.Screenshot.monitors

                    delegate: Rectangle {
                        required property var modelData

                        width: (content.width - (Apriell.Screenshot.monitors.length - 1) * 6) / Apriell.Screenshot.monitors.length
                        height: 48
                        color: monitorHover.hovered ? Apriell.Theme.retroHighlight : (modelData.focused ? Apriell.Theme.retroDivider : "transparent")
                        border.color: modelData.focused ? Apriell.Theme.retroHighlight : Apriell.Theme.retroSecondary
                        border.width: 1
                        Behavior on color { ColorAnimation { duration: Apriell.Theme.retroRowDuration } }

                        Column {
                            anchors.centerIn: parent
                            spacing: 3

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.name
                                color: monitorHover.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
                                font.family: Apriell.Theme.retroFontFamily
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.width + " × " + modelData.height
                                color: monitorHover.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroSecondary
                                font.family: Apriell.Theme.retroFontFamily
                                font.pixelSize: 9
                            }
                        }

                        HoverHandler { id: monitorHover }
                        TapHandler { onTapped: Apriell.Screenshot.capture(modelData.name) }
                    }
                }
            }

            Rectangle {
                width: parent.width
                height: 24
                color: cancelHover.hovered ? Apriell.Theme.retroHighlight : "transparent"
                Behavior on color { ColorAnimation { duration: Apriell.Theme.retroRowDuration } }

                Text {
                    anchors.centerIn: parent
                    text: "Cancel"
                    color: cancelHover.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 10
                }

                HoverHandler { id: cancelHover }
                TapHandler { onTapped: Apriell.Screenshot.close() }
            }
        }
    }
}
