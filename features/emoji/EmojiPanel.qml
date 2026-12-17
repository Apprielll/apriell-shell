import QtQuick
import Quickshell
import Quickshell.Wayland
import "../.." as Apriell

PanelWindow {
    id: panelWindow

    required property var modelData
    readonly property string screenName: modelData ? modelData.name : "screen"
    readonly property bool opened: Apriell.EmojiData.opened && Apriell.EmojiData.screenName === screenName
    property int categoryIndex: 0
    property int selectedIndex: -1
    property var visibleEntries: []
    property bool panelShown: false
    property bool closing: false
    readonly property var categoryGlyphs: ["🕘", "😀", "👍", "🍁", "🍜", "🎮", "🚀", "💻", "✨"]

    screen: modelData
    anchors { top: true; left: true; bottom: true }
    implicitWidth: opened || closing ? screen.width : 1
    margins.top: Apriell.Theme.retroBarHeight
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    color: "transparent"
    visible: true
    WlrLayershell.namespace: "apriell-emoji"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        enabled: panelWindow.opened
        onActivated: Apriell.EmojiData.close()
    }

    function selectedEntry() {
        return selectedIndex >= 0 && selectedIndex < visibleEntries.length ? visibleEntries[selectedIndex] : null;
    }

    function rebuild(reset) {
        const previous = reset ? "" : (selectedEntry() ? selectedEntry().emoji : "");
        visibleEntries = Apriell.EmojiData.search(searchField.text, Apriell.EmojiData.categories[categoryIndex]);
        const retained = visibleEntries.findIndex(item => item.emoji === previous);
        selectedIndex = visibleEntries.length ? (retained >= 0 ? retained : 0) : -1;
        if (reset)
            gridFlick.contentY = 0;
        Qt.callLater(scrollSelected);
    }

    function select(index) {
        if (index < 0 || index >= visibleEntries.length)
            return;
        selectedIndex = index;
        Qt.callLater(scrollSelected);
    }

    function scrollSelected() {
        if (selectedIndex < 0)
            return;
        const top = 4 + Math.floor(selectedIndex / 8) * 42;
        if (top < gridFlick.contentY)
            gridFlick.contentY = top;
        else if (top + 40 > gridFlick.contentY + gridFlick.height)
            gridFlick.contentY = top + 40 - gridFlick.height;
    }

    function setCategory(index) {
        categoryIndex = (index + Apriell.EmojiData.categories.length) % Apriell.EmojiData.categories.length;
        searchField.text = "";
        rebuild(true);
        searchField.forceActiveFocus();
    }

    function copySelected() {
        const item = selectedEntry();
        if (item)
            Apriell.EmojiData.copy(item.emoji);
    }

    onOpenedChanged: {
        if (opened) {
            closeTimer.stop();
            closing = false;
            categoryIndex = 0;
            searchField.text = "";
            rebuild(true);
            panelShown = true;
            Qt.callLater(() => searchField.forceActiveFocus());
        } else {
            closing = true;
            panelShown = false;
            closeTimer.restart();
        }
    }

    Component.onCompleted: Apriell.EmojiData.registerScreen(screenName)

    Connections {
        target: Apriell.EmojiData
        function onEntriesChanged() { panelWindow.rebuild(false); }
        function onRecentValuesChanged() { panelWindow.rebuild(false); }
    }

    Timer {
        id: closeTimer
        interval: 220
        onTriggered: panelWindow.closing = false
    }

    Item {
        anchors.fill: parent
        visible: panelWindow.opened
        MouseArea {
            anchors.fill: parent
            onClicked: Apriell.EmojiData.close()
        }
    }

    Rectangle {
        x: frame.x + 3
        y: frame.y + 3
        width: frame.width
        height: frame.height
        color: Apriell.Theme.retroHighlight
        visible: panelWindow.opened || panelWindow.closing
        opacity: panelWindow.panelShown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    }

    Rectangle {
        id: frame
        width: Math.min(500, panelWindow.screen.width * 0.94)
        height: 436
        x: (panelWindow.width - width) / 2
        y: (panelWindow.height - height) / 2 + (panelWindow.panelShown ? 0 : 6)
        color: Qt.rgba(46 / 255, 45 / 255, 42 / 255, 0.94)
        border.width: 2
        border.color: Apriell.Theme.retroHighlight
        visible: panelWindow.opened || panelWindow.closing
        opacity: panelWindow.panelShown ? 1 : 0
        Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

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
                    width: parent.width - 82
                    height: parent.height
                    verticalAlignment: TextInput.AlignVCenter
                    color: Apriell.Theme.retroText
                    selectionColor: Apriell.Theme.retroHighlight
                    selectedTextColor: Apriell.Theme.retroBackground
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 13
                    clip: true
                    focus: panelWindow.opened
                    onTextChanged: panelWindow.rebuild(true)

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        text: "Search emoji"
                        color: Apriell.Theme.retroMuted
                        font: searchField.font
                        visible: !searchField.text
                    }

                    Keys.onPressed: (event) => {
                        if (event.key === Qt.Key_Escape) {
                            Apriell.EmojiData.close();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            panelWindow.copySelected();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Right) {
                            panelWindow.select(Math.min(panelWindow.visibleEntries.length - 1, panelWindow.selectedIndex + 1));
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Left) {
                            panelWindow.select(Math.max(0, panelWindow.selectedIndex - 1));
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Down) {
                            panelWindow.select(Math.min(panelWindow.visibleEntries.length - 1, panelWindow.selectedIndex + 8));
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up) {
                            panelWindow.select(Math.max(0, panelWindow.selectedIndex - 8));
                            event.accepted = true;
                        } else if ((event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) && !searchField.text.trim()) {
                            panelWindow.setCategory(panelWindow.categoryIndex + (event.key === Qt.Key_Backtab || (event.modifiers & Qt.ShiftModifier) ? -1 : 1));
                            event.accepted = true;
                        }
                    }
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: searchField.text.trim() ? panelWindow.visibleEntries.length + "/" + Apriell.EmojiData.entries.length : ""
                    color: Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 12
                }

                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 1
                    color: Qt.rgba(222 / 255, 219 / 255, 210 / 255, 0.1)
                }
            }

            Item {
                width: parent.width
                height: 44
                Row {
                    x: 8
                    y: 6
                    spacing: 2
                    Repeater {
                        model: Apriell.EmojiData.categories.length
                        delegate: Item {
                            required property int index
                            width: (frame.width - 4 - 16 - 16) / 9
                            height: 32
                            Rectangle {
                                anchors.fill: parent
                                color: index === panelWindow.categoryIndex && !searchField.text.trim() ? Apriell.Theme.retroHighlight : "transparent"
                                border.width: 1
                                border.color: index === panelWindow.categoryIndex && !searchField.text.trim() ? Apriell.Theme.retroHighlight : tabMouse.containsMouse ? Apriell.Theme.retroText : "transparent"
                            }
                            Text {
                                anchors.centerIn: parent
                                text: panelWindow.categoryGlyphs[index]
                                font.family: "Noto Color Emoji"
                                font.pixelSize: 16
                            }
                            MouseArea {
                                id: tabMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                onClicked: panelWindow.setCategory(index)
                            }
                        }
                    }
                }
                Rectangle {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 1
                    color: Qt.rgba(222 / 255, 219 / 255, 210 / 255, 0.1)
                }
            }

            Item {
                width: parent.width
                height: 26
                Text {
                    x: 12
                    y: 8
                    text: searchField.text.trim() ? "Results" : Apriell.EmojiData.categories[panelWindow.categoryIndex]
                    color: Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 11
                    font.letterSpacing: 0.8
                    font.capitalization: Font.AllUppercase
                }
            }

            Item {
                width: parent.width
                height: 232

                Flickable {
                    id: gridFlick
                    anchors.fill: parent
                    clip: true
                    contentHeight: grid.implicitHeight + 12
                    boundsBehavior: Flickable.StopAtBounds

                    Grid {
                        id: grid
                        x: 10
                        y: 4
                        columns: 8
                        columnSpacing: 2
                        rowSpacing: 2
                        Repeater {
                            model: panelWindow.visibleEntries
                            delegate: Item {
                                required property var modelData
                                required property int index
                                width: (gridFlick.width - 20 - 14) / 8
                                height: 40
                                Rectangle {
                                    anchors.fill: parent
                                    color: index === panelWindow.selectedIndex ? Apriell.Theme.retroHighlight : "transparent"
                                    border.width: 1
                                    border.color: index === panelWindow.selectedIndex ? Apriell.Theme.retroHighlight : "transparent"
                                }
                                Text {
                                    anchors.centerIn: parent
                                    text: modelData.emoji
                                    font.family: "Noto Color Emoji"
                                    font.pixelSize: 22
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onEntered: panelWindow.select(index)
                                    onClicked: {
                                        panelWindow.select(index);
                                        Apriell.EmojiData.copy(modelData.emoji);
                                    }
                                }
                            }
                        }
                    }
                }

                Text {
                    x: 12
                    y: 30
                    width: parent.width - 24
                    horizontalAlignment: Text.AlignHCenter
                    text: !Apriell.EmojiData.loaded ? (Apriell.EmojiData.error || "Loading emoji") : searchField.text.trim() ? "No matches" : panelWindow.categoryIndex === 0 ? "No recent emoji" : "No matches"
                    visible: panelWindow.visibleEntries.length === 0
                    color: Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 13
                }
            }

            Item {
                width: parent.width
                height: 56
                Rectangle {
                    width: parent.width
                    height: 1
                    color: Qt.rgba(222 / 255, 219 / 255, 210 / 255, 0.1)
                }
                Text {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: panelWindow.selectedEntry() ? panelWindow.selectedEntry().emoji : ""
                    font.family: "Noto Color Emoji"
                    font.pixelSize: 30
                }
                Column {
                    x: 60
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    Text {
                        text: panelWindow.selectedEntry() ? panelWindow.selectedEntry().name : ""
                        color: Apriell.Theme.retroText
                        font.family: Apriell.Theme.retroFontFamily
                        font.pixelSize: 13
                    }
                    Text {
                        text: panelWindow.selectedEntry() ? ":" + panelWindow.selectedEntry().code + ":" : ""
                        color: Apriell.Theme.retroSecondary
                        font.family: Apriell.Theme.retroFontFamily
                        font.pixelSize: 12
                    }
                }
            }

            Item {
                width: parent.width
                height: 35
                Rectangle {
                    width: parent.width
                    height: 1
                    color: Qt.rgba(222 / 255, 219 / 255, 210 / 255, 0.1)
                }
                Row {
                    x: 12
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 16
                    Repeater {
                        model: ["←↑↓→ move", "↵ copy", "tab category", "esc close"]
                        delegate: Text {
                            required property string modelData
                            text: modelData
                            color: Apriell.Theme.retroSecondary
                            font.family: Apriell.Theme.retroFontFamily
                            font.pixelSize: 12
                        }
                    }
                }
            }
        }
    }
}
