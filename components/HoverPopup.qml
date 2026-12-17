import QtQuick
import Quickshell
import Quickshell.Hyprland
import ".." as Apriell

PopupWindow {
    id: win

    required property Item target
    required property string name
    property int panelWidth: 268
    property string instance: ""
    property bool centeredOnTarget: false
    property bool keyboardFocusRequested: false
    default property alias content: holder.data
    readonly property bool shown: Apriell.PanelController.current === instance + name

    anchor.item: target
    anchor.edges: centeredOnTarget ? Edges.Top | Edges.Left : Edges.Bottom | Edges.Right
    anchor.gravity: centeredOnTarget ? Edges.Bottom | Edges.Right : Edges.Bottom | Edges.Left
    anchor.rect.x: centeredOnTarget ? (target.width - panelWidth) / 2 : 0
    anchor.rect.y: centeredOnTarget ? target.height + 6 : 0
    anchor.rect.width: centeredOnTarget ? 1 : target.width
    anchor.rect.height: centeredOnTarget ? 1 : target.height
    anchor.adjustment: centeredOnTarget ? PopupAdjustment.FlipX | PopupAdjustment.SlideX : PopupAdjustment.All
    anchor.margins.top: centeredOnTarget ? 0 : 6
    grabFocus: false
    implicitWidth: panelWidth + Apriell.Theme.retroShadowOffset
    implicitHeight: Math.max(2, holder.implicitHeight + 4) + Apriell.Theme.retroShadowOffset
    color: "transparent"
    visible: shown || frame.opacity > 0.01

    function focusInput(input) {
        keyboardFocusRequested = true;
        Qt.callLater(() => input.forceActiveFocus());
    }

    Rectangle {
        x: Apriell.Theme.retroShadowOffset
        y: frame.y + Apriell.Theme.retroShadowOffset
        width: frame.width
        height: frame.height
        color: Apriell.Theme.retroShadow
        opacity: frame.opacity
    }

    Rectangle {
        id: frame

        width: win.panelWidth
        height: parent.height - Apriell.Theme.retroShadowOffset
        y: win.shown ? 0 : -6
        color: Apriell.Theme.retroPanel
        border.width: Apriell.Theme.retroPanelOutline
        border.color: Apriell.Theme.retroHighlight
        opacity: win.shown ? 1 : 0

        HoverHandler {
            onHoveredChanged: hovered ? Apriell.PanelController.keep() : Apriell.PanelController.scheduleClose()
        }

        Column {
            id: holder

            width: parent.width - 4
            x: 2
            y: 2
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutCubic
            }

        }

        Behavior on y {
            NumberAnimation {
                duration: 200
                easing.type: Easing.OutCubic
            }
        }

    }

    HyprlandFocusGrab {
        id: focusGrab

        windows: [win]
        active: win.shown && win.keyboardFocusRequested
        onCleared: if (win.shown) Apriell.PanelController.closeNow()
    }

}
