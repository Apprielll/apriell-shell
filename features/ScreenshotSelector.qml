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
    implicitWidth: panelWidth
    implicitHeight: surface.implicitHeight
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: Apriell.Screenshot.opened && onFocusedScreen
    WlrLayershell.namespace: "apriell-screenshot-selector"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Rectangle {
        id: surface

        width: selector.width
        implicitHeight: content.implicitHeight + 24
        color: Qt.rgba(10 / 255, 10 / 255, 10 / 255, 0.97)
        border.color: Qt.rgba(1, 1, 1, 0.2)
        border.width: 1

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
                    color: Apriell.Theme.text
                    font.family: Apriell.Theme.fontFamily
                    font.pixelSize: 10
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1
                }

                Text {
                    text: "Choose a monitor"
                    color: Apriell.Theme.sub
                    font.family: Apriell.Theme.fontFamily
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
                        color: monitorHover.hovered ? Apriell.Theme.hover : (modelData.focused ? Qt.rgba(1, 1, 1, 0.1) : "transparent")
                        border.color: modelData.focused ? Apriell.Theme.hi : Qt.rgba(1, 1, 1, 0.18)
                        border.width: 1

                        Column {
                            anchors.centerIn: parent
                            spacing: 3

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.name
                                color: Apriell.Theme.text
                                font.family: Apriell.Theme.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: modelData.width + " × " + modelData.height
                                color: Apriell.Theme.sub
                                font.family: Apriell.Theme.fontFamily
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
                color: cancelHover.hovered ? Apriell.Theme.hover : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "Cancel"
                    color: Apriell.Theme.sub
                    font.family: Apriell.Theme.fontFamily
                    font.pixelSize: 10
                }

                HoverHandler { id: cancelHover }
                TapHandler { onTapped: Apriell.Screenshot.close() }
            }
        }
    }
}
