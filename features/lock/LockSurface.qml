import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../.." as Apriell

WlSessionLockSurface {
    id: surface

    required property WlSessionLock lock
    property string keyboardLayout: "Unknown"
    color: Apriell.Theme.retroBackground

    function refreshLayout() {
        if (!layoutProcess.running)
            layoutProcess.running = true;
    }

    Process {
        id: layoutProcess
        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const devices = JSON.parse(text);
                    const keyboards = devices.keyboards || [];
                    const active = keyboards.find(device => device.main) || keyboards[0];
                    surface.keyboardLayout = active ? (active.active_keymap || "Unknown") : "Unknown";
                } catch (error) {
                    surface.keyboardLayout = "Unknown";
                }
            }
        }
    }

    Timer {
        interval: 2000
        running: surface.lock.secure
        repeat: true
        onTriggered: surface.refreshLayout()
    }

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    Rectangle {
        anchors.fill: parent
        color: Apriell.Theme.retroDesktop

        Image {
            anchors.fill: parent
            source: Apriell.Wallpaper.current ? "file://" + Apriell.Wallpaper.current : ""
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(surface.width, surface.height)
            layer.enabled: true
            layer.effect: MultiEffect {
                autoPaddingEnabled: false
                blurEnabled: true
                blur: 0.6
                blurMax: 32
            }
        }

        Rectangle {
            anchors.fill: parent
            color: "#b52e2d2a"
        }

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 30
            color: Apriell.Theme.retroBackground

            Text {
                anchors.left: parent.left
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: "APRIELL  /  LOCKED"
                color: Apriell.Theme.retroText
                font.family: Apriell.Theme.retroFontFamily
                font.pixelSize: 13
            }
        }

        ColumnLayout {
            anchors.centerIn: parent
            width: Math.min(440, parent.width - 40)
            spacing: 14

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatDateTime(clock.date, "HH:mm")
                color: Apriell.Theme.retroText
                font.family: Apriell.Theme.retroFontFamily
                font.pixelSize: Math.min(82, Math.max(46, surface.height * 0.08))
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatDateTime(clock.date, "dddd, dd MMMM yyyy")
                color: Apriell.Theme.retroText
                font.family: Apriell.Theme.retroFontFamily
                font.pixelSize: 18
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 54
                Layout.topMargin: 26
                color: Apriell.Theme.retroBackground
                border.width: Apriell.Theme.retroPanelOutline
                border.color: Apriell.LockScreen.failures ? Apriell.Theme.retroAlert : Apriell.Theme.retroText

                TextInput {
                    id: input
                    anchors.fill: parent
                    anchors.margins: 12
                    color: Apriell.Theme.retroText
                    selectionColor: Apriell.Theme.retroHighlight
                    selectedTextColor: Apriell.Theme.retroInverse
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 18
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: TextInput.Password
                    enabled: !Apriell.LockScreen.busy
                    focus: true
                    onAccepted: {
                        const value = text;
                        clear();
                        Apriell.LockScreen.submit(value);
                    }
                }

                Text {
                    anchors.left: input.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Password"
                    visible: !input.text && !input.activeFocus
                    color: Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 18
                }
            }

            Text {
                Layout.fillWidth: true
                text: Apriell.LockScreen.feedback
                horizontalAlignment: Text.AlignHCenter
                color: Apriell.LockScreen.failures ? Apriell.Theme.retroAlert : Apriell.Theme.retroText
                font.family: Apriell.Theme.retroFontFamily
                font.pixelSize: 14
            }

            Text {
                Layout.fillWidth: true
                text: "KEYBOARD  " + surface.keyboardLayout
                horizontalAlignment: Text.AlignHCenter
                color: Apriell.Theme.retroSecondary
                font.family: Apriell.Theme.retroFontFamily
                font.pixelSize: 12
                elide: Text.ElideRight
            }
        }
    }

    Component.onCompleted: refreshLayout()
}
