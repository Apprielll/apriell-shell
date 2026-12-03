import QtQuick
import "../.." as Apriell
import "../../components"

Item {
    id: row

    required property string label
    required property string icon
    required property real value
    property bool muted: false
    property bool canToggle: false
    signal setValue(real value)
    signal toggle()
    signal dragChanged(bool dragging)

    implicitWidth: parent ? parent.width : 0
    implicitHeight: 32

    Row {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 10

        Item {
            width: 14
            height: 20
            anchors.verticalCenter: parent.verticalCenter

            Icon {
                anchors.centerIn: parent
                name: row.icon
                stroke: Apriell.Theme.text
            }

            TapHandler {
                enabled: row.canToggle
                onTapped: row.toggle()
            }
        }

        Text {
            width: 76
            height: parent.height
            verticalAlignment: Text.AlignVCenter
            text: row.label
            color: Apriell.Theme.sub
            font.family: Apriell.Theme.fontFamily
            font.pixelSize: 11
            font.letterSpacing: 0.8
        }

        Item {
            id: track
            width: Math.max(0, parent.width - 14 - 76 - 36 - 30)
            height: 10
            anchors.verticalCenter: parent.verticalCenter

            Row {
                anchors.fill: parent
                spacing: 2

                Repeater {
                    model: Math.max(1, Math.ceil(track.width / 8))

                    Rectangle {
                        required property int index
                        width: Math.max(0, Math.min(6, track.width - index * 8))
                        height: 10
                        color: Qt.rgba(1, 1, 1, 0.14)

                        Rectangle {
                            width: Math.max(0, Math.min(parent.width, track.width * row.value / 100 - index * 8))
                            height: parent.height
                            color: Apriell.Theme.hi
                            opacity: row.muted ? 0.25 : 1
                        }
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton
                preventStealing: true
                onPressed: (mouse) => {
                    row.dragChanged(true);
                    row.setValue(mouse.x / width * 100);
                }
                onPositionChanged: (mouse) => {
                    if (pressed)
                        row.setValue(mouse.x / width * 100);
                }
                onReleased: row.dragChanged(false)
                onCanceled: row.dragChanged(false)
            }

            WheelHandler {
                onWheel: (event) => {
                    row.setValue(row.value + (event.angleDelta.y > 0 ? 5 : -5));
                    event.accepted = true;
                }
            }
        }

        Text {
            width: 36
            height: parent.height
            horizontalAlignment: Text.AlignRight
            verticalAlignment: Text.AlignVCenter
            text: row.muted ? "MUTE" : String(Math.round(row.value))
            color: Apriell.Theme.text
            font.family: Apriell.Theme.fontFamily
            font.pixelSize: 12
        }
    }
}
