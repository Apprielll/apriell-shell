import QtQuick
import Quickshell
import Quickshell.Wayland
import "../.." as Apriell

PanelWindow {
    id: panelWindow

    required property var modelData
    readonly property string screenName: modelData ? modelData.name : "screen"
    readonly property bool opened: Apriell.Passwords.opened && Apriell.Passwords.screenName === screenName
    property var filteredEntries: []
    property alias searchText: searchField.text
    property int selectedIndex: 0
    property bool confirmLock: false
    property bool panelShown: false
    property bool closing: false

    screen: modelData
    anchors { top: true; left: true; bottom: true }
    implicitWidth: opened || closing ? screen.width : 1
    margins.top: Apriell.Theme.retroBarHeight
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    color: "transparent"
    visible: true
    WlrLayershell.namespace: "apriell-passwords"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function rebuild() {
        const query = searchField.text.toLowerCase().trim();
        filteredEntries = Apriell.Passwords.entries.filter(entry => (entry.name + " " + entry.username + " " + entry.website).toLowerCase().includes(query));
        selectedIndex = Math.min(selectedIndex, Math.max(0, filteredEntries.length - 1));
    }

    function selectedEntry() {
        return filteredEntries.length ? filteredEntries[selectedIndex] : null;
    }

    function act(action) {
        const entry = selectedEntry();
        if (entry)
            Apriell.Passwords.act(entry.id, action);
    }

    onOpenedChanged: {
        if (opened) {
            closing = false;
            closeTimer.stop();
            panelShown = true;
            confirmLock = false;
            searchField.text = "";
            rebuild();
            Qt.callLater(() => Apriell.Passwords.status === "unlocked" ? searchField.forceActiveFocus() : mainKeys.forceActiveFocus());
        } else {
            closing = true;
            panelShown = false;
            closeTimer.restart();
        }
    }

    Component.onCompleted: Apriell.Passwords.registerScreen(screenName)

    Connections {
        target: Apriell.Passwords
        function onEntriesChanged() { panelWindow.rebuild(); }
        function onStatusChanged() {
            if (panelWindow.opened)
                Qt.callLater(() => Apriell.Passwords.status === "unlocked" ? searchField.forceActiveFocus() : mainKeys.forceActiveFocus());
        }
    }

    Timer {
        id: closeTimer
        interval: 220
        onTriggered: panelWindow.closing = false
    }

    Item {
        anchors.fill: parent
        visible: panelWindow.opened
        MouseArea { anchors.fill: parent; onClicked: Apriell.Passwords.close() }
    }

    Rectangle {
        x: frame.x + 3
        y: frame.y + 3
        width: frame.width
        height: frame.height
        color: Apriell.Theme.retroHighlight
        visible: panelWindow.opened || panelWindow.closing
        opacity: panelWindow.panelShown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 180 } }
    }

    Rectangle {
        id: frame
        width: Math.min(780, panelWindow.screen.width * 0.94)
        height: Math.min(460, panelWindow.screen.height * 0.76)
        x: (panelWindow.width - width) / 2
        y: (panelWindow.height - height) / 2 + (panelWindow.panelShown ? 0 : 6)
        color: Qt.rgba(46 / 255, 45 / 255, 42 / 255, 0.94)
        border.width: 2
        border.color: Apriell.Theme.retroHighlight
        visible: panelWindow.opened || panelWindow.closing
        opacity: panelWindow.panelShown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 180 } }
        Behavior on y { NumberAnimation { duration: 180 } }

        Item {
            id: mainKeys
            anchors.fill: parent
            focus: panelWindow.opened && Apriell.Passwords.status !== "unlocked"
            Keys.onPressed: event => {
                if (event.key === Qt.Key_Escape) {
                    Apriell.Passwords.close();
                    event.accepted = true;
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    if (Apriell.Passwords.status === "locked")
                        Apriell.Passwords.operation("unlock");
                    event.accepted = true;
                }
            }
        }

        Column {
            x: 2
            y: 2
            width: parent.width - 4
            height: parent.height - 4

            Item {
                width: parent.width
                height: 39
                Text {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: ">"
                    color: Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 13
                }
                TextInput {
                    id: searchField
                    x: 30
                    width: parent.width - 90
                    height: parent.height
                    visible: Apriell.Passwords.status === "unlocked"
                    color: Apriell.Theme.retroText
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 13
                    onTextChanged: panelWindow.rebuild()
                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        text: "Search passwords"
                        color: Apriell.Theme.retroMuted
                        font: searchField.font
                        visible: !searchField.text
                    }
                    Keys.onPressed: event => {
                        if (panelWindow.confirmLock) {
                            if (event.key === Qt.Key_Escape) { panelWindow.confirmLock = false; event.accepted = true; }
                            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { panelWindow.confirmLock = false; Apriell.Passwords.operation("lock"); event.accepted = true; }
                        }
                        else if (event.key === Qt.Key_Escape) { Apriell.Passwords.close(); event.accepted = true; }
                        else if (event.key === Qt.Key_Up) { panelWindow.selectedIndex = Math.max(0, panelWindow.selectedIndex - 1); event.accepted = true; }
                        else if (event.key === Qt.Key_Down) { panelWindow.selectedIndex = Math.min(panelWindow.filteredEntries.length - 1, panelWindow.selectedIndex + 1); event.accepted = true; }
                        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { panelWindow.act("auto"); event.accepted = true; }
                        else if (event.key === Qt.Key_U && event.modifiers & Qt.ControlModifier) { panelWindow.act("user"); event.accepted = true; }
                        else if (event.key === Qt.Key_P && event.modifiers & Qt.ControlModifier) { panelWindow.act("pass"); event.accepted = true; }
                        else if (event.key === Qt.Key_Y && event.modifiers & Qt.ControlModifier) { panelWindow.act("copy-pass"); event.accepted = true; }
                        else if (event.key === Qt.Key_H && event.modifiers & Qt.ControlModifier) { panelWindow.act("reveal"); event.accepted = true; }
                        else if (event.key === Qt.Key_L && event.modifiers & Qt.ControlModifier) { panelWindow.confirmLock = true; event.accepted = true; }
                    }
                }
                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: Apriell.Passwords.status === "unlocked" ? panelWindow.filteredEntries.length + "/" + Apriell.Passwords.entries.length : "PASSWORDS"
                    color: Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 12
                }
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: Apriell.Theme.retroDivider }
            }

            Item {
                width: parent.width
                height: parent.height - 72

                Column {
                    anchors.centerIn: parent
                    width: parent.width - 40
                    spacing: 20
                    visible: Apriell.Passwords.status !== "unlocked"
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: Apriell.Passwords.status === "missing" ? "LOGIN KEYRING UNAVAILABLE" : "LOGIN KEYRING LOCKED"
                        color: Apriell.Theme.retroText
                        font.family: Apriell.Theme.retroFontFamily
                        font.pixelSize: 20
                    }
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: Apriell.Passwords.status === "missing" ? "GNOME Keyring Login collection was not found" : "Authenticate with GNOME Keyring to unlock"
                        color: Apriell.Theme.retroSecondary
                        font.family: Apriell.Theme.retroFontFamily
                        font.pixelSize: 13
                    }
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 174
                        height: 34
                        color: Apriell.Theme.retroHighlight
                        Text {
                            anchors.centerIn: parent
                        text: Apriell.Passwords.status === "missing" ? "UNAVAILABLE" : "UNLOCK VAULT"
                            color: Apriell.Theme.retroBackground
                            font.family: Apriell.Theme.retroFontFamily
                            font.pixelSize: 13
                        }
                        MouseArea { anchors.fill: parent; enabled: Apriell.Passwords.status === "locked"; onClicked: Apriell.Passwords.operation("unlock") }
                    }
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        text: Apriell.Passwords.error
                        color: Apriell.Theme.retroAlert
                        font.family: Apriell.Theme.retroFontFamily
                        font.pixelSize: 12
                    }
                }

                Flickable {
                    id: listFlick
                    width: Math.round(parent.width / 2.1)
                    height: parent.height
                    visible: Apriell.Passwords.status === "unlocked"
                    contentHeight: listColumn.implicitHeight
                    clip: true
                    Column {
                        id: listColumn
                        width: listFlick.width
                        Repeater {
                            model: panelWindow.filteredEntries
                            delegate: Rectangle {
                                required property var modelData
                                required property int index
                                width: listColumn.width
                                height: 38
                                color: index === panelWindow.selectedIndex ? Apriell.Theme.retroHighlight : "transparent"
                                Rectangle { width: 3; height: parent.height; color: index === panelWindow.selectedIndex ? Apriell.Theme.retroBackground : Apriell.Theme.retroSecondary }
                                Rectangle {
                                    x: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 32
                                    height: 22
                                    color: "transparent"
                                    border.width: 1
                                    border.color: index === panelWindow.selectedIndex ? Apriell.Theme.retroBackground : Apriell.Theme.retroText
                                    Text { anchors.centerIn: parent; text: modelData.name.slice(0, 2).toUpperCase(); color: parent.border.color; font.family: Apriell.Theme.retroFontFamily; font.pixelSize: 11 }
                                }
                                Text { x: 54; anchors.verticalCenter: parent.verticalCenter; width: Math.max(0, parent.width - x - 112); text: modelData.name; elide: Text.ElideRight; color: index === panelWindow.selectedIndex ? Apriell.Theme.retroBackground : Apriell.Theme.retroText; font.family: Apriell.Theme.retroFontFamily; font.pixelSize: 13 }
                                Text { anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter; width: 100; horizontalAlignment: Text.AlignRight; text: modelData.website; elide: Text.ElideRight; color: index === panelWindow.selectedIndex ? Apriell.Theme.retroInverse : Apriell.Theme.retroSecondary; font.family: Apriell.Theme.retroFontFamily; font.pixelSize: 11 }
                                MouseArea { anchors.fill: parent; hoverEnabled: true; onEntered: panelWindow.selectedIndex = index; onClicked: { panelWindow.selectedIndex = index; panelWindow.act("auto"); } }
                            }
                        }
                    }
                }
                Rectangle { x: listFlick.width; width: 1; height: parent.height; visible: Apriell.Passwords.status === "unlocked"; color: Apriell.Theme.retroDivider }
                Column {
                    x: listFlick.width + 15
                    y: 20
                    width: parent.width - x - 15
                    spacing: 14
                    visible: Apriell.Passwords.status === "unlocked"
                    readonly property var entry: panelWindow.selectedEntry()
                    Text { width: parent.width; text: parent.entry ? parent.entry.website.toUpperCase() : ""; color: Apriell.Theme.retroSecondary; font.family: Apriell.Theme.retroFontFamily; font.pixelSize: 11; elide: Text.ElideRight }
                    Text { width: parent.width; text: parent.entry ? parent.entry.name : "No entries"; color: Apriell.Theme.retroText; font.family: Apriell.Theme.retroFontFamily; font.pixelSize: 15; wrapMode: Text.Wrap }
                    Text { width: parent.width; text: parent.entry ? "USER  " + parent.entry.username : ""; color: Apriell.Theme.retroSecondary; font.family: "JetBrains Mono"; font.pixelSize: 12; wrapMode: Text.WrapAnywhere }
                    Text { width: parent.width; text: parent.entry ? "PASS  ••••••••••••" : ""; color: Apriell.Theme.retroText; font.family: "JetBrains Mono"; font.pixelSize: 12 }
                    Text { width: parent.width; text: parent.entry ? "Auto-type  " + Apriell.Passwords.autoTypeSequence.map(step => "{" + (step === "username" ? "USER" : step === "password" ? "PASS" : step.toUpperCase()) + "}").join("") : ""; color: Apriell.Theme.retroSecondary; font.family: "JetBrains Mono"; font.pixelSize: 12 }
                    Text { width: parent.width; text: Apriell.Passwords.error; color: Apriell.Theme.retroAlert; font.family: Apriell.Theme.retroFontFamily; font.pixelSize: 12; wrapMode: Text.Wrap }
                }
                Text { anchors.centerIn: listFlick; text: Apriell.Passwords.entries.length ? "No matches" : "No entries yet"; visible: Apriell.Passwords.status === "unlocked" && !panelWindow.filteredEntries.length; color: Apriell.Theme.retroSecondary; font.family: Apriell.Theme.retroFontFamily; font.pixelSize: 13 }
            }

            Item {
                width: parent.width
                height: 32
                Rectangle { width: parent.width; height: 1; color: Apriell.Theme.retroDivider }
                Text {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: Apriell.Passwords.status === "unlocked" ? "↵ auto-type   ctrl+u user   ctrl+p pass   ctrl+y copy 30s   ctrl+h reveal   ctrl+l lock   esc close" : "↵ continue   esc close"
                    color: Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 11
                }
            }
        }

        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 40, 500)
            height: 156
            z: 5
            visible: panelWindow.confirmLock
            color: Apriell.Theme.retroBackground
            border.width: 2
            border.color: Apriell.Theme.retroText
            Column {
                anchors.centerIn: parent
                width: parent.width - 30
                spacing: 13
                Text { width: parent.width; text: "LOCK LOGIN KEYRING?"; color: Apriell.Theme.retroText; font.family: Apriell.Theme.retroFontFamily; font.pixelSize: 17; horizontalAlignment: Text.AlignHCenter }
                Text { width: parent.width; text: "Other apps using the Login keyring may need to unlock it again."; color: Apriell.Theme.retroSecondary; font.family: Apriell.Theme.retroFontFamily; font.pixelSize: 12; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 16
                    Rectangle { width: 90; height: 30; color: Apriell.Theme.retroHighlight; Text { anchors.centerIn: parent; text: "LOCK"; color: Apriell.Theme.retroBackground; font.family: Apriell.Theme.retroFontFamily; font.pixelSize: 12 } MouseArea { anchors.fill: parent; onClicked: { panelWindow.confirmLock = false; Apriell.Passwords.operation("lock"); } } }
                    Rectangle { width: 90; height: 30; color: "transparent"; border.width: 1; border.color: Apriell.Theme.retroText; Text { anchors.centerIn: parent; text: "CANCEL"; color: Apriell.Theme.retroText; font.family: Apriell.Theme.retroFontFamily; font.pixelSize: 12 } MouseArea { anchors.fill: parent; onClicked: panelWindow.confirmLock = false } }
                }
            }
        }
    }
}
