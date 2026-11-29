import QtQuick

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
    color: invertOnHover && hover.hovered ? Theme.hi : hover.hovered ? Theme.hover : Theme.pill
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
                hovered ? PanelController.open(pill.panel) : PanelController.scheduleClose();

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
