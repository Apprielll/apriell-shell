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

    width: parent ? parent.width : 336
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
            color: row.holiday ? Apriell.Theme.retroAlert : Apriell.Theme.retroSecondary
            font.family: Apriell.Theme.retroFontFamily
            font.pixelSize: 11
            elide: Text.ElideRight
        }

        Text {
            width: row.event.kind === "manual" ? 175 : 190
            anchors.verticalCenter: parent.verticalCenter
            text: (row.upcoming && !row.event.allDay ? Qt.formatDateTime(new Date(row.event.start), "HH:mm") + " " : "") + row.event.title
            color: row.holiday ? Apriell.Theme.retroAlert : Apriell.Theme.retroText
            font.family: Apriell.Theme.retroFontFamily
            font.pixelSize: Apriell.Theme.retroFontSize
            font.weight: row.live ? Font.Bold : Font.Normal
            elide: Text.ElideRight
        }

        Rectangle {
            visible: row.live
            anchors.verticalCenter: parent.verticalCenter
            width: 30
            height: 16
            color: Apriell.Theme.retroHighlight

            Text {
                anchors.centerIn: parent
                text: "NOW"
                color: Apriell.Theme.retroInverse
                font.family: Apriell.Theme.retroFontFamily
                font.pixelSize: 10
                font.weight: Font.Bold
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: row.upcoming ? row.countdown() : row.event.kind === "manual" ? "manual" : ""
            color: Apriell.Theme.retroSecondary
            font.family: Apriell.Theme.retroFontFamily
            font.pixelSize: 10
            visible: text.length > 0
        }

        Rectangle {
            visible: row.event.kind === "manual"
            width: 18
            height: 20
            color: hover.hovered ? Apriell.Theme.retroHighlight : "transparent"
            Behavior on color { ColorAnimation { duration: Apriell.Theme.retroRowDuration } }

            Text {
                anchors.centerIn: parent
                text: "×"
                color: hover.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroSecondary
                font.family: Apriell.Theme.retroFontFamily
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
