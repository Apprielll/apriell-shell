import QtQuick
import QtQuick.Effects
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
    implicitWidth: panelWidth
    implicitHeight: Math.max(2, holder.childrenRect.height + 2)
    color: "transparent"
    visible: shown || frame.opacity > 0.01

    function focusInput(input) {
        keyboardFocusRequested = true;
        Qt.callLater(() => input.forceActiveFocus());
    }

    Rectangle {
        id: frame

        anchors.fill: parent
        color: "#111111"
        border.color: Qt.rgba(1, 1, 1, 0.16)
        opacity: win.shown ? 1 : 0
        layer.enabled: true

        HoverHandler {
            onHoveredChanged: hovered ? Apriell.PanelController.keep() : Apriell.PanelController.scheduleClose()
        }

        Column {
            id: holder

            width: parent.width - 2
            x: 1
            y: 1
        }

        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowBlur: 0.55
            shadowVerticalOffset: 8
            shadowColor: Qt.rgba(0, 0, 0, 0.55)
        }

        Behavior on opacity {
            NumberAnimation {
                duration: 160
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
