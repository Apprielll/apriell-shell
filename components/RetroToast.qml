import QtQuick
import Quickshell
import Quickshell.Wayland
import ".." as Apriell

PanelWindow {
    id: toastWindow

    required property var modelData
    property string message: ""
    property string messageScreen: ""
    property bool failed: false
    readonly property bool showing: message !== "" && messageScreen === modelData.name

    screen: modelData
    anchors { top: true; right: true }
    margins.top: 44
    margins.right: 12
    implicitWidth: toastText.implicitWidth + 27
    implicitHeight: toastText.implicitHeight + 19
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    color: "transparent"
    visible: showing
    WlrLayershell.namespace: "apriell-retro-toast"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Rectangle {
        x: 3
        y: 3
        width: parent.width - 3
        height: parent.height - 3
        color: Qt.rgba(0, 0, 0, 0.5)
    }

    Rectangle {
        width: parent.width - 3
        height: parent.height - 3
        color: Apriell.Theme.retroHighlight
        border.width: 2
        border.color: Apriell.Theme.retroHighlight
        Text {
            id: toastText
            x: 12
            y: 8
            text: toastWindow.message
            color: toastWindow.failed ? Apriell.Theme.retroAlert : Apriell.Theme.retroBackground
            font.family: Apriell.Theme.retroFontFamily
            font.pixelSize: 13
        }
    }
}
