import QtQuick
import ".." as Apriell

Rectangle {
    id: pill

    default property alias content: row.data
    property string panel: ""
    property bool isOff: false
    property bool invertOnHover: false
    readonly property bool hovered: hover.hovered
    readonly property color foreground: hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText

    signal clicked()

    implicitHeight: Apriell.Theme.retroControlHeight
    implicitWidth: row.implicitWidth + 18
    color: hovered ? Apriell.Theme.retroHighlight : "transparent"
    opacity: isOff ? 0.45 : 1

    Row {
        id: row

        anchors.centerIn: parent
        spacing: 6
    }

    HoverHandler {
        id: hover

        onHoveredChanged: {
            if (pill.panel !== "")
                hovered ? Apriell.PanelController.open(pill.panel) : Apriell.PanelController.scheduleClose();

        }
    }

    TapHandler {
        onTapped: pill.clicked()
    }

    Behavior on color {
        ColorAnimation {
            duration: Apriell.Theme.retroHoverDuration
        }

    }

}
