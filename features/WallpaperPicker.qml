import QtQuick
import Quickshell
import Quickshell.Wayland
import ".." as Apriell

PanelWindow {
    id: picker

    required property var modelData
    readonly property bool active: Apriell.Wallpaper.opened && Apriell.Wallpaper.screenName === modelData.name
    screen: modelData
    anchors { top: true; left: true; right: true; bottom: true }
    margins.top: Apriell.Theme.retroBarHeight
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    color: "transparent"
    visible: active
    WlrLayershell.namespace: "qs-wallpaper"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: active ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function select(index, shouldScroll) {
        const count = Apriell.Wallpaper.files.length;
        if (!count)
            return;
        const next = (index + count) % count;
        Apriell.Wallpaper.selected = next;
        Apriell.Wallpaper.preview = Apriell.Wallpaper.files[next];
        if (shouldScroll)
            strip.positionViewAtIndex(next, ListView.Center);
    }

    Item {
        anchors.fill: parent
        visible: picker.active

        MouseArea {
            anchors.fill: parent
            onClicked: Apriell.Wallpaper.close(false)
        }

        Rectangle {
            x: panel.x + Apriell.Theme.retroShadowOffset
            y: panel.y + Apriell.Theme.retroShadowOffset
            width: panel.width
            height: panel.height
            color: Apriell.Theme.retroShadow
            opacity: panel.opacity
        }

        Rectangle {
            id: panel
            anchors.centerIn: parent
            width: Math.min(720, parent.width * 0.94)
            height: thumbnailHeight + 48
            color: Apriell.Theme.retroPanel
            border.width: Apriell.Theme.retroPanelOutline
            border.color: Apriell.Theme.retroHighlight
            clip: true
            scale: picker.active ? 1 : 0.98
            opacity: picker.active ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 180 } }
            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
            }

            readonly property real thumbnailWidth: Math.min(180, width * 0.42)
            readonly property real thumbnailHeight: thumbnailWidth * 9 / 16

            ListView {
                id: strip
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                height: panel.thumbnailHeight * 1.1
                orientation: ListView.Horizontal
                spacing: 12
                leftMargin: (width - panel.thumbnailWidth) / 2
                rightMargin: leftMargin
                clip: true
                model: Apriell.Wallpaper.files

                delegate: Item {
                    required property int index
                    required property string modelData
                    width: panel.thumbnailWidth
                    height: strip.height

                    Item {
                        id: tile
                        anchors.centerIn: parent
                        width: panel.thumbnailWidth
                        height: panel.thumbnailHeight
                        opacity: Apriell.Wallpaper.selected === index ? 1 : 0.5
                        scale: Apriell.Wallpaper.selected === index ? 1.08 : 1
                        Behavior on opacity { NumberAnimation { duration: 150 } }
                        Behavior on scale { NumberAnimation { duration: 180 } }

                        Image {
                            anchors.fill: parent
                            source: "file://" + modelData
                            asynchronous: true
                            cache: true
                            fillMode: Image.PreserveAspectCrop
                            sourceSize: Qt.size(width * 2, height * 2)
                        }

                        Rectangle {
                            anchors.fill: parent
                            color: "transparent"
                            border.width: Apriell.Wallpaper.selected === index ? 2 : 1
                            border.color: Apriell.Wallpaper.selected === index ? Apriell.Theme.retroHighlight : Apriell.Theme.retroSecondary
                        }

                        Rectangle {
                            visible: modelData === Apriell.Wallpaper.current
                            width: 6
                            height: 6
                            color: Apriell.Theme.retroHighlight
                            anchors { right: parent.right; top: parent.top; margins: 5 }
                        }
                    }

                    HoverHandler {
                        onHoveredChanged: if (hovered && Apriell.Wallpaper.selected !== index)
                            picker.select(index, false)
                    }

                    TapHandler {
                        acceptedButtons: Qt.LeftButton
                        onTapped: {
                            picker.select(index, false);
                            Apriell.Wallpaper.close(true);
                        }
                    }
                }
            }
        }

        Keys.onPressed: (event) => {
            if (event.key === Qt.Key_Left || event.key === Qt.Key_Up)
                picker.select(Apriell.Wallpaper.selected - 1, true);
            else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down)
                picker.select(Apriell.Wallpaper.selected + 1, true);
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)
                Apriell.Wallpaper.close(true);
            else if (event.key === Qt.Key_Escape)
                Apriell.Wallpaper.close(false);
            else if (event.key === Qt.Key_R)
                picker.select(Math.floor(Math.random() * Apriell.Wallpaper.files.length), true);
            else
                return;
            event.accepted = true;
        }

        focus: picker.active
        Component.onCompleted: if (picker.active) forceActiveFocus()
        onVisibleChanged: {
            if (visible) {
                const selected = Apriell.Wallpaper.files.indexOf(Apriell.Wallpaper.current);
                Apriell.Wallpaper.selected = Math.max(0, selected);
                Apriell.Wallpaper.preview = "";
                Qt.callLater(() => {
                    strip.positionViewAtIndex(Apriell.Wallpaper.selected, ListView.Center);
                    forceActiveFocus();
                });
            }
        }
    }
}
