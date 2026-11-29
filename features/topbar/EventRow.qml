import QtQuick
import "../.." as Apriell

Item {
    id: row

    required property var event
    property bool upcoming: false
    readonly property bool holiday: event.kind === "holiday"
    readonly property bool live: !holiday && new Date(event.start) <= new Date() && new Date(event.end) > new Date()

    signal removeRequested()

    function countdown() {
        const start = new Date(event.start);
        const now = new Date();
        const days = Math.round((new Date(start.getFullYear(), start.getMonth(), start.getDate()) - new Date(now.getFullYear(), now.getMonth(), now.getDate())) / 8.64e+07);
        if (days === 0) {
            const mins = Math.max(0, Math.round((start - now) / 60000));
            return mins < 60 ? "in " + mins + "m" : "in " + Math.floor(mins / 60) + "h";
        }
        return days === 1 ? "tomorrow" : "in " + days + "d";
    }

    width: 338
    height: 24

    Row {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 8
        spacing: 8

        Text {
            width: 50
            anchors.verticalCenter: parent.verticalCenter
            text: row.upcoming ? new Date(row.event.start).toLocaleDateString(Qt.locale("en_GB"), "d MMM") : row.event.allDay ? "All day" : Qt.formatDateTime(new Date(row.event.start), "HH:mm")
            color: row.holiday ? Apriell.Theme.red : Apriell.Theme.sub
            font.family: Apriell.Theme.fontFamily
            font.pixelSize: 10
            elide: Text.ElideRight
        }

        Text {
            width: row.event.kind === "manual" ? 175 : 190
            anchors.verticalCenter: parent.verticalCenter
            text: (row.upcoming && !row.event.allDay ? Qt.formatDateTime(new Date(row.event.start), "HH:mm") + " " : "") + row.event.title
            color: row.holiday ? Apriell.Theme.red : Apriell.Theme.text
            font.family: Apriell.Theme.fontFamily
            font.pixelSize: 11
            font.weight: row.live ? Font.Bold : Font.Normal
            elide: Text.ElideRight
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: row.live ? "NOW" : row.upcoming ? row.countdown() : row.event.kind === "manual" ? "manual" : ""
            color: row.live ? Apriell.Theme.solid : Apriell.Theme.sub
            font.family: Apriell.Theme.fontFamily
            font.pixelSize: row.live ? 9 : 10
            font.weight: row.live ? Font.Bold : Font.Normal
            visible: text.length > 0
        }

        Rectangle {
            visible: row.event.kind === "manual"
            width: 18
            height: 20
            color: hover.hovered ? Apriell.Theme.hi : "transparent"

            Text {
                anchors.centerIn: parent
                text: "×"
                color: hover.hovered ? Apriell.Theme.solid : Apriell.Theme.sub
                font.family: Apriell.Theme.fontFamily
                font.pixelSize: 14
            }

            HoverHandler {
                id: hover
            }

            TapHandler {
                onTapped: row.removeRequested()
            }

        }

    }

}
