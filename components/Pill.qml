import QtQuick
import ".." as Apriell

Rectangle {
    id: pill

    default property alias content: row.data
    property string panel: ""
    property bool isOff: false
    property bool invertOnHover: false
    readonly property bool hovered: hover.hovered

    signal clicked()

    implicitHeight: 24
    implicitWidth: row.implicitWidth + 18
    color: invertOnHover && hover.hovered ? Apriell.Theme.hi : hover.hovered ? Apriell.Theme.hover : Apriell.Theme.pill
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
            duration: 150
        }

    }

}
