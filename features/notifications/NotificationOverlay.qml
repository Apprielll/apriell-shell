import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../.." as Apriell
import "../../components"

PanelWindow {
    id: overlay

    readonly property string scope: (modelData ? modelData.name : "screen") + ":"
    readonly property bool drawerOpen: Apriell.Notifications.drawerOpen && Apriell.Notifications.panelInstance === scope
    readonly property int railWidth: 360
    required property var modelData

    screen: modelData
    anchors {
        top: true
        right: true
        bottom: true
    }
    margins.top: 0
    exclusiveZone: 0
    implicitWidth: drawerOpen ? railWidth * 2 : (Apriell.Notifications.toasts.length > 0 ? railWidth : 0)
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "apriell-notifications"
    WlrLayershell.keyboardFocus: drawerOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    Behavior on implicitWidth {
        NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
    }

    Rectangle {
        x: overlay.railWidth
        width: overlay.railWidth
        height: parent.height
        color: Qt.rgba(10 / 255, 10 / 255, 10 / 255, 0.97)
        border.color: Qt.rgba(1, 1, 1, 0.16)
        border.width: overlay.drawerOpen ? 1 : 0
        visible: overlay.drawerOpen
        clip: true

        Column {
            anchors.fill: parent
            spacing: 0

            Item {
                width: parent.width
                height: 42

                Icon {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    name: "bell"
                }

                Text {
                    x: 34
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Notifications"
                    color: Apriell.Theme.text
                    font.family: Apriell.Theme.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }

                Text {
                    x: 164
                    anchors.verticalCenter: parent.verticalCenter
                    text: "DND"
                    color: Apriell.Theme.sub
                    font.family: Apriell.Theme.fontFamily
                    font.pixelSize: 10
                    font.letterSpacing: 0.8
                }

                Rectangle {
                    x: 198
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30
                    height: 16
                    color: Apriell.Notifications.dnd ? Apriell.Theme.hi : Qt.rgba(1, 1, 1, 0.14)

                    Rectangle {
                        x: Apriell.Notifications.dnd ? 16 : 2
                        y: 2
                        width: 12
                        height: 12
                        color: Apriell.Notifications.dnd ? Apriell.Theme.solid : Apriell.Theme.text
                    }

                    TapHandler {
                        onTapped: Apriell.Notifications.dnd = !Apriell.Notifications.dnd
                    }
                }

                Rectangle {
                    x: 278
                    anchors.verticalCenter: parent.verticalCenter
                    width: 68
                    height: 28
                    color: clearHover.hovered ? Apriell.Theme.hover : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "Clear"
                        color: Apriell.Theme.sub
                        font.family: Apriell.Theme.fontFamily
                        font.pixelSize: 11
                    }

                    HoverHandler { id: clearHover }
                    TapHandler { onTapped: Apriell.Notifications.clearHistory() }
                }
            }

            Rectangle { width: parent.width; height: 1; color: Qt.rgba(1, 1, 1, 0.1) }

            Flickable {
                width: parent.width
                height: parent.height - 43
                clip: true
                contentHeight: historyColumn.implicitHeight
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: historyColumn
                    width: parent.width

                    Text {
                        visible: Apriell.Notifications.history.length === 0
                        x: 10
                        y: 14
                        text: "No notifications"
                        color: Apriell.Theme.sub
                        font.family: Apriell.Theme.fontFamily
                        font.pixelSize: 11
                    }

                    Repeater {
                        model: Apriell.Notifications.history

                        delegate: Rectangle {
                            required property var modelData
                            width: historyColumn.width
                            height: 82
                            color: modelData.urgency === 2 ? Apriell.Theme.hi : "transparent"

                            Text {
                                x: 10
                                y: 10
                                width: 22
                                height: 20
                                text: modelData.ic
                                color: parent.modelData.urgency === 2 ? Apriell.Theme.solid : Apriell.Theme.text
                                font.family: Apriell.Theme.fontFamily
                                font.pixelSize: 9
                                font.bold: true
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                Rectangle {
                                    anchors.fill: parent
                                    color: "transparent"
                                    border.width: 1
                                    border.color: parent.parent.modelData.urgency === 2 ? Qt.rgba(0, 0, 0, 0.5) : Qt.rgba(1, 1, 1, 0.3)
                                }
                            }

                            Text {
                                x: 40; y: 9; width: 225
                                text: modelData.app.toUpperCase()
                                color: modelData.urgency === 2 ? "#1a1a1a" : Apriell.Theme.sub
                                font.family: Apriell.Theme.fontFamily
                                font.pixelSize: 10
                                font.letterSpacing: 0.8
                                elide: Text.ElideRight
                            }

                            Text {
                                x: 40; y: 25; width: 225
                                text: Qt.formatTime(modelData.time, "HH:mm")
                                color: modelData.urgency === 2 ? "#1a1a1a" : Apriell.Theme.sub
                                font.family: Apriell.Theme.fontFamily
                                font.pixelSize: 10
                            }

                            Text {
                                x: 40; y: 41; width: 250
                                text: modelData.title
                                color: modelData.urgency === 2 ? Apriell.Theme.solid : Apriell.Theme.text
                                font.family: Apriell.Theme.fontFamily
                                font.pixelSize: 12
                                font.bold: true
                                elide: Text.ElideRight
                            }

                            Text {
                                x: 40; y: 59; width: 275
                                text: modelData.body
                                color: modelData.urgency === 2 ? "#1a1a1a" : Apriell.Theme.sub
                                font.family: Apriell.Theme.fontFamily
                                font.pixelSize: 11
                                elide: Text.ElideRight
                            }

                            Rectangle {
                                x: parent.width - 34; y: 5; width: 24; height: 24
                                color: historyRemove.hovered ? Apriell.Theme.hover : "transparent"
                                Text { anchors.centerIn: parent; text: "×"; color: Apriell.Theme.sub; font.pixelSize: 14 }
                                HoverHandler { id: historyRemove }
                                TapHandler { onTapped: Apriell.Notifications.removeHistory(modelData.id) }
                            }

                            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Qt.rgba(1, 1, 1, 0.08) }
                        }
                    }
                }
            }
        }
    }

    Item {
        x: 0
        y: 0
        width: overlay.railWidth
        height: parent.height
        clip: true

        Column {
            id: toastColumn
            width: parent.width
            spacing: 1

            Repeater {
                model: Apriell.Notifications.toasts.slice().reverse()

                delegate: Item {
                    id: toast
                    required property var modelData
                    property bool entered: false
                    property bool hovered: false
                    property int remaining: modelData.remaining
                    width: toastColumn.width
                    height: modelData.closing ? implicitHeight : card.implicitHeight
                    implicitHeight: card.implicitHeight
                    opacity: modelData.closing ? 0 : entered ? 1 : 0
                    x: modelData.closing || !entered ? width : 0
                    Component.onCompleted: Qt.callLater(() => entered = true)
                    Behavior on opacity { NumberAnimation { duration: 180 } }
                    Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                    Rectangle {
                        id: card
                        width: parent.width
                        implicitHeight: content.implicitHeight + 2
                        color: toast.modelData.urgency === 2 ? Apriell.Theme.hi : Qt.rgba(10 / 255, 10 / 255, 10 / 255, 0.94)
                        property int accent: toast.modelData.urgency === 0 ? 77 : 191
                        border.width: 0

                        Rectangle {
                            width: 3
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            color: toast.modelData.urgency === 2 ? Apriell.Theme.solid : Qt.rgba(1, 1, 1, card.accent / 255)
                        }

                        Column {
                            id: content
                            x: 3
                            width: parent.width - 3
                            padding: 0

                            Item {
                                width: parent.width
                                height: 30

                                Rectangle {
                                    x: 7; y: 5; width: 20; height: 20
                                    color: "transparent"
                                    border.width: 1
                                    border.color: toast.modelData.urgency === 2 ? Qt.rgba(0, 0, 0, 0.5) : Qt.rgba(1, 1, 1, 0.3)
                                    Text {
                                        anchors.fill: parent
                                        text: toast.modelData.ic
                                        color: toast.modelData.urgency === 2 ? Apriell.Theme.solid : Apriell.Theme.text
                                        font.family: Apriell.Theme.fontFamily
                                        font.pixelSize: 9
                                        font.bold: true
                                        horizontalAlignment: Text.AlignHCenter
                                        verticalAlignment: Text.AlignVCenter
                                    }
                                }

                                Text {
                                    x: toast.modelData.urgency === 2 ? 47 : 35; width: parent.width - (toast.modelData.urgency === 2 ? 124 : 112)
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: toast.modelData.app.toUpperCase()
                                    color: toast.modelData.urgency === 2 ? "#1a1a1a" : Apriell.Theme.sub
                                    font.family: Apriell.Theme.fontFamily
                                    font.pixelSize: 10
                                    font.letterSpacing: 0.8
                                    elide: Text.ElideRight
                                }

                                Rectangle {
                                    visible: toast.modelData.urgency === 2
                                    x: 35
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 6
                                    height: 6
                                    color: Apriell.Theme.solid
                                    SequentialAnimation on opacity {
                                        loops: Animation.Infinite
                                        NumberAnimation { to: 0.25; duration: 600 }
                                        NumberAnimation { to: 1; duration: 600 }
                                    }
                                }

                                Text {
                                    x: parent.width - 67
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Qt.formatTime(toast.modelData.time, "HH:mm")
                                    color: toast.modelData.urgency === 2 ? "#1a1a1a" : Apriell.Theme.sub
                                    font.family: Apriell.Theme.fontFamily
                                    font.pixelSize: 10
                                }

                                Rectangle {
                                    x: parent.width - 29; y: 3; width: 24; height: 24
                                    color: toastClose.hovered ? Apriell.Theme.hi : "transparent"
                                    Text {
                                        anchors.centerIn: parent
                                        text: "×"
                                        color: toastClose.hovered ? Apriell.Theme.solid : (toast.modelData.urgency === 2 ? Apriell.Theme.solid : Apriell.Theme.sub)
                                        font.pixelSize: 14
                                    }
                                    HoverHandler { id: toastClose }
                                    TapHandler { onTapped: Apriell.Notifications.dismiss(toast.modelData) }
                                }
                            }

                            Text {
                                x: 7; width: parent.width - 17
                                text: toast.modelData.title
                                textFormat: Text.PlainText
                                color: toast.modelData.urgency === 0 ? Apriell.Theme.sub : (toast.modelData.urgency === 2 ? Apriell.Theme.solid : Apriell.Theme.text)
                                font.family: Apriell.Theme.fontFamily
                                font.pixelSize: 12
                                font.weight: toast.modelData.urgency === 0 ? Font.DemiBold : Font.Bold
                                elide: Text.ElideRight
                            }

                            Text {
                                visible: toast.modelData.progress < 0
                                x: 7; width: parent.width - 17
                                text: toast.modelData.body
                                textFormat: Text.PlainText
                                color: toast.modelData.urgency === 2 ? "#1a1a1a" : Apriell.Theme.sub
                                font.family: Apriell.Theme.fontFamily
                                font.pixelSize: 11
                                wrapMode: Text.Wrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                                bottomPadding: 9
                                topPadding: 3
                            }

                            Column {
                                visible: toast.modelData.progress >= 0
                                width: parent.width
                                spacing: 4
                                Rectangle {
                                    x: 10; width: parent.width - 20; height: 4
                                    color: Qt.rgba(1, 1, 1, 0.12)
                                    Rectangle { width: parent.width * toast.modelData.progress / 100; height: parent.height; color: toast.modelData.urgency === 2 ? Apriell.Theme.solid : Apriell.Theme.hi }
                                }
                                Text {
                                    x: 10; width: parent.width - 20
                                    text: toast.modelData.progress + "%" + (toast.modelData.body ? " · " + toast.modelData.body : "")
                                    color: toast.modelData.urgency === 2 ? "#1a1a1a" : Apriell.Theme.sub
                                    font.family: Apriell.Theme.fontFamily
                                    font.pixelSize: 10
                                    bottomPadding: 8
                                }
                            }

                            Row {
                                visible: toast.modelData.actions && toast.modelData.actions.length > 0
                                width: parent.width - 16
                                x: 8
                                spacing: 4
                                Repeater {
                                    model: toast.modelData.actions
                                    delegate: Rectangle {
                                        required property var modelData
                                        required property int index
                                        width: (parent.width - (toast.modelData.actions.length - 1) * 4) / toast.modelData.actions.length
                                        height: 30
                                        color: actionHover.hovered ? Qt.rgba(1, 1, 1, 0.2) : Qt.rgba(1, 1, 1, 0.08)
                                        Text { anchors.centerIn: parent; text: modelData.text; color: toast.modelData.urgency === 2 ? Apriell.Theme.solid : Apriell.Theme.text; font.family: Apriell.Theme.fontFamily; font.pixelSize: 11 }
                                        HoverHandler { id: actionHover }
                                        TapHandler { onTapped: Apriell.Notifications.runAction(toast.modelData, index) }
                                    }
                                }
                            }

                            Item { width: 1; height: 8; visible: toast.modelData.actions && toast.modelData.actions.length > 0 }
                        }

                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: parent.width
                            height: 2
                            color: "transparent"
                            Rectangle {
                                width: toast.modelData.timeout > 0 ? parent.width * Math.max(0, toast.remaining / toast.modelData.timeout) : 0
                                height: parent.height
                                color: toast.modelData.urgency === 2 ? Apriell.Theme.solid : Apriell.Theme.hi
                            }
                        }

                        HoverHandler {
                            onHoveredChanged: toast.hovered = hovered
                        }

                        MouseArea {
                            anchors.fill: parent
                            z: -1
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            onClicked: (mouse) => {
                                if (mouse.button === Qt.RightButton) {
                                    Apriell.Notifications.toasts.slice().forEach((item) => Apriell.Notifications.dismiss(item));
                                } else if (mouse.button === Qt.MiddleButton) {
                                    if (toast.modelData.actions.length > 0)
                                        Apriell.Notifications.runAction(toast.modelData, 0);
                                    else
                                        Apriell.Notifications.dismiss(toast.modelData);
                                } else {
                                    Apriell.Notifications.dismiss(toast.modelData);
                                }
                            }
                        }

                    }

                    Timer {
                        interval: 100
                        repeat: true
                        running: toast.modelData.timeout > 0 && !toast.modelData.closing
                        onTriggered: {
                            if (toast.hovered)
                                return;
                            toast.remaining -= interval;
                            if (toast.remaining <= 0)
                                Apriell.Notifications.closeToast(toast.modelData, "expire");
                        }
                    }

                    Timer {
                        interval: 180
                        running: toast.modelData.closing
                        onTriggered: Apriell.Notifications.finishToast(toast.modelData)
                    }
                }
            }
        }
    }

    Connections {
        target: Apriell.PanelController
        function onCurrentChanged() {
            if (Apriell.Notifications.drawerOpen && Apriell.PanelController.current !== Apriell.Notifications.panelInstance + "notif")
                Apriell.Notifications.drawerOpen = false;
        }
    }

    HyprlandFocusGrab {
        windows: [overlay]
        active: overlay.drawerOpen
        onCleared: Apriell.Notifications.closeDrawer()
    }
}
