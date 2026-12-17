import QtQuick
import Quickshell
import Quickshell.Wayland
import "../.." as Apriell

PanelWindow {
    id: panelWindow

    required property var modelData
    readonly property string screenName: modelData ? modelData.name : "screen"
    readonly property bool opened: Apriell.Snippets.opened && Apriell.Snippets.screenName === screenName
    readonly property bool narrow: screen.width <= 640
    property var filteredEntries: []
    property int selectedIndex: -1
    property int selectedId: -1
    property bool formMode: false
    property int formId: -1
    property bool formPending: false
    property string feedback: ""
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
    WlrLayershell.namespace: "apriell-snippets"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        enabled: panelWindow.opened
        onActivated: {
            if (panelWindow.formMode)
                panelWindow.cancelEdit();
            else
                Apriell.Snippets.close();
        }
    }

    function fuzzy(query, source) {
        let position = 0;
        const needle = query.toLowerCase();
        const haystack = source.toLowerCase();
        for (const character of needle) {
            position = haystack.indexOf(character, position);
            if (position < 0)
                return false;
            position++;
        }
        return true;
    }

    function selectedEntry() {
        return selectedIndex >= 0 && selectedIndex < filteredEntries.length ? filteredEntries[selectedIndex] : null;
    }

    function rebuild(reset) {
        const previous = reset ? -1 : selectedId;
        const oldIndex = selectedIndex;
        const query = searchField.text.trim();
        filteredEntries = Apriell.Snippets.entries.filter(entry => fuzzy(query, entry.name + " " + entry.category + " " + entry.content));
        const retained = filteredEntries.findIndex(entry => entry.id === previous);
        selectedIndex = filteredEntries.length ? retained >= 0 ? retained : reset ? 0 : Math.max(0, Math.min(oldIndex, filteredEntries.length - 1)) : -1;
        selectedId = selectedIndex >= 0 ? filteredEntries[selectedIndex].id : -1;
    }

    function select(index) {
        if (index < 0 || index >= filteredEntries.length)
            return;
        selectedIndex = index;
        selectedId = filteredEntries[index].id;
        Qt.callLater(scrollSelected);
    }

    function scrollSelected() {
        const top = selectedIndex * 38 + 4;
        if (top < listFlick.contentY)
            listFlick.contentY = top;
        else if (top + 38 > listFlick.contentY + listFlick.height)
            listFlick.contentY = top + 38 - listFlick.height;
    }

    function beginEdit(entry) {
        if (formPending)
            return;
        formId = entry ? entry.id : -1;
        nameField.text = entry ? entry.name : "";
        categoryField.text = entry ? entry.category : "";
        contentField.text = entry ? entry.content : "";
        formMode = true;
        Qt.callLater(() => nameField.forceActiveFocus());
    }

    function cancelEdit() {
        if (formPending)
            return;
        formMode = false;
        Qt.callLater(() => searchField.forceActiveFocus());
    }

    function saveEdit() {
        if (formPending)
            return;
        if (!nameField.text.trim()) {
            showFeedback("Name is required");
            return;
        }
        if (!contentField.text) {
            showFeedback("Content is required");
            return;
        }
        formPending = Apriell.Snippets.save(formId < 0 ? null : formId, nameField.text, categoryField.text, contentField.text);
        if (!formPending)
            showFeedback("Snippet store busy");
    }

    function handleFormKey(event) {
        if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_1) {
            nameField.forceActiveFocus();
            event.accepted = true;
        } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_2) {
            categoryField.forceActiveFocus();
            event.accepted = true;
        } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_3) {
            contentField.forceActiveFocus();
            event.accepted = true;
        } else if (event.key === Qt.Key_Escape) {
            cancelEdit();
            event.accepted = true;
        } else if (event.key === Qt.Key_S && (event.modifiers & Qt.ControlModifier)) {
            saveEdit();
            event.accepted = true;
        }
    }

    function showFeedback(message) {
        feedback = message;
        feedbackTimer.restart();
    }

    onOpenedChanged: {
        if (opened) {
            closeTimer.stop();
            closing = false;
            formMode = false;
            formPending = false;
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

    Component.onCompleted: Apriell.Snippets.registerScreen(screenName)

    Connections {
        target: Apriell.Snippets
        function onEntriesChanged() { panelWindow.rebuild(false); }
        function onOperationFinished(action, identifier, success) {
            if (!panelWindow.opened)
                return;
            if (action === "save") {
                panelWindow.formPending = false;
                if (success) {
                    panelWindow.formMode = false;
                    panelWindow.showFeedback("Snippet saved");
                    Qt.callLater(() => searchField.forceActiveFocus());
                } else {
                    panelWindow.showFeedback("Could not save snippet");
                }
            } else if (action === "delete") {
                panelWindow.showFeedback(success ? "Snippet removed" : "Could not remove snippet");
            }
        }
    }

    Timer {
        id: closeTimer
        interval: 220
        onTriggered: panelWindow.closing = false
    }

    Timer {
        id: feedbackTimer
        interval: 1800
        onTriggered: panelWindow.feedback = ""
    }

    Item {
        anchors.fill: parent
        visible: panelWindow.opened
        MouseArea {
            anchors.fill: parent
            onClicked: Apriell.Snippets.close()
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
        width: Math.min(780, panelWindow.screen.width * 0.94)
        height: Math.min(460, panelWindow.screen.height * 0.76)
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
            spacing: 0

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
                    focus: panelWindow.opened && !panelWindow.formMode
                    onTextChanged: panelWindow.rebuild(true)

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        text: "Search snippets"
                        color: Apriell.Theme.retroMuted
                        font: searchField.font
                        visible: !searchField.text
                    }

                    Keys.onPressed: event => {
                        if (event.key === Qt.Key_Escape) {
                            Apriell.Snippets.close();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_N && (event.modifiers & Qt.ControlModifier)) {
                            panelWindow.beginEdit(null);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_E && (event.modifiers & Qt.ControlModifier)) {
                            const entry = panelWindow.selectedEntry();
                            if (entry)
                                panelWindow.beginEdit(entry);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Delete) {
                            const entry = panelWindow.selectedEntry();
                            if (entry && !Apriell.Snippets.remove(entry.id))
                                panelWindow.showFeedback("Snippet store busy");
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            const entry = panelWindow.selectedEntry();
                            if (entry)
                                Apriell.Snippets.paste(entry.id);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab) {
                            panelWindow.select(Math.max(0, panelWindow.selectedIndex - 1));
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab) {
                            panelWindow.select(Math.min(panelWindow.filteredEntries.length - 1, panelWindow.selectedIndex + 1));
                            event.accepted = true;
                        }
                    }
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: searchField.text || Apriell.Snippets.entries.length ? panelWindow.filteredEntries.length + "/" + Apriell.Snippets.entries.length : ""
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
                height: parent.height - 39 - 32

                Flickable {
                    id: listFlick
                    width: panelWindow.narrow ? parent.width : Math.round(parent.width / 2.1)
                    height: parent.height
                    visible: !panelWindow.narrow || !panelWindow.formMode
                    clip: true
                    contentHeight: listColumn.implicitHeight + 4
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: listColumn
                        y: 4
                        width: listFlick.width
                        spacing: 0

                        Repeater {
                            model: panelWindow.filteredEntries

                            delegate: Item {
                                required property var modelData
                                required property int index
                                width: listColumn.width
                                height: 38

                                Rectangle {
                                    anchors.fill: parent
                                    color: index === panelWindow.selectedIndex ? Apriell.Theme.retroHighlight : "transparent"
                                }

                                Rectangle {
                                    width: 3
                                    height: parent.height
                                    color: index === panelWindow.selectedIndex ? Apriell.Theme.retroBackground : Qt.rgba(222 / 255, 219 / 255, 210 / 255, 0.3)
                                }

                                Rectangle {
                                    x: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 32
                                    height: 22
                                    color: "transparent"
                                    border.width: 1
                                    border.color: index === panelWindow.selectedIndex ? Apriell.Theme.retroBackground : Apriell.Theme.retroText
                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.category.slice(0, 2).toUpperCase()
                                        color: parent.border.color
                                        font.family: Apriell.Theme.retroFontFamily
                                        font.pixelSize: 11
                                        font.bold: true
                                    }
                                }

                                Text {
                                    x: 54
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.max(0, parent.width - x - 80)
                                    text: modelData.name
                                    color: index === panelWindow.selectedIndex ? Apriell.Theme.retroBackground : Apriell.Theme.retroText
                                    font.family: Apriell.Theme.retroFontFamily
                                    font.pixelSize: 13
                                    elide: Text.ElideRight
                                }

                                Text {
                                    anchors.right: parent.right
                                    anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.category
                                    color: index === panelWindow.selectedIndex ? Apriell.Theme.retroInverse : Apriell.Theme.retroSecondary
                                    font.family: Apriell.Theme.retroFontFamily
                                    font.pixelSize: 12
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    onEntered: panelWindow.select(index)
                                    onClicked: {
                                        panelWindow.select(index);
                                        Apriell.Snippets.paste(modelData.id);
                                    }
                                }
                            }
                        }
                    }
                }

                Text {
                    anchors.top: parent.top
                    anchors.topMargin: 30
                    x: 12
                    width: listFlick.width - 24
                    horizontalAlignment: Text.AlignHCenter
                    text: Apriell.Snippets.error && !Apriell.Snippets.entries.length ? Apriell.Snippets.error : Apriell.Snippets.entries.length ? "No matches" : "No snippets yet"
                    visible: panelWindow.filteredEntries.length === 0 && !panelWindow.formMode
                    color: Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 13
                }

                Rectangle {
                    x: listFlick.width
                    width: 1
                    height: parent.height
                    visible: !panelWindow.narrow
                    color: Qt.rgba(222 / 255, 219 / 255, 210 / 255, 0.1)
                }

                Flickable {
                    id: previewFlick
                    x: panelWindow.narrow ? 0 : listFlick.width + 1
                    width: Math.max(0, parent.width - x)
                    height: parent.height
                    visible: !panelWindow.narrow || panelWindow.formMode
                    clip: true
                    contentHeight: previewColumn.implicitHeight + 24
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: previewColumn
                        x: 14
                        y: 12
                        width: previewFlick.width - 28
                        spacing: 10
                        readonly property var entry: panelWindow.selectedEntry()

                        Text {
                            width: parent.width
                            text: panelWindow.formMode ? (panelWindow.formId < 0 ? "NEW SNIPPET · CTRL+S SAVE · ESC CANCEL" : "EDIT SNIPPET · CTRL+S SAVE · ESC CANCEL") : previewColumn.entry ? previewColumn.entry.category.toUpperCase() + " · " + previewColumn.entry.content.split("\n").length + " LINE(S)" : ""
                            color: Apriell.Theme.retroSecondary
                            font.family: Apriell.Theme.retroFontFamily
                            font.pixelSize: 11
                            font.letterSpacing: 0.8
                        }

                        Text {
                            width: parent.width
                            text: previewColumn.entry && !panelWindow.formMode ? previewColumn.entry.content : ""
                            visible: !panelWindow.formMode
                            color: Apriell.Theme.retroText
                            font.family: "JetBrains Mono"
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            lineHeight: 1.55
                            lineHeightMode: Text.ProportionalHeight
                            wrapMode: Text.WrapAnywhere
                        }

                        TextInput {
                            id: nameField
                            width: parent.width
                            height: 34
                            visible: panelWindow.formMode
                            enabled: panelWindow.formMode && !panelWindow.formPending
                            color: Apriell.Theme.retroText
                            font.family: "JetBrains Mono"
                            font.pixelSize: 13
                            verticalAlignment: TextInput.AlignVCenter
                            leftPadding: 8
                            rightPadding: 8
                            clip: true
                            Keys.priority: Keys.BeforeItem
                            Keys.onPressed: event => panelWindow.handleFormKey(event)
                            Rectangle { anchors.fill: parent; z: -1; color: "transparent"; border.width: 1; border.color: parent.activeFocus ? Apriell.Theme.retroText : Apriell.Theme.retroSecondary }
                            Text { x: 8; anchors.verticalCenter: parent.verticalCenter; text: "Title"; color: Apriell.Theme.retroMuted; font: nameField.font; visible: !nameField.text }
                        }

                        TextInput {
                            id: categoryField
                            width: parent.width
                            height: 34
                            visible: panelWindow.formMode
                            enabled: panelWindow.formMode && !panelWindow.formPending
                            color: Apriell.Theme.retroText
                            font.family: "JetBrains Mono"
                            font.pixelSize: 13
                            verticalAlignment: TextInput.AlignVCenter
                            leftPadding: 8
                            rightPadding: 8
                            clip: true
                            Keys.priority: Keys.BeforeItem
                            Keys.onPressed: event => panelWindow.handleFormKey(event)
                            Rectangle { anchors.fill: parent; z: -1; color: "transparent"; border.width: 1; border.color: parent.activeFocus ? Apriell.Theme.retroText : Apriell.Theme.retroSecondary }
                            Text { x: 8; anchors.verticalCenter: parent.verticalCenter; text: "Category"; color: Apriell.Theme.retroMuted; font: categoryField.font; visible: !categoryField.text }
                        }

                        Item {
                            width: parent.width
                            height: 190
                            visible: panelWindow.formMode

                            TapHandler {
                                onTapped: contentField.forceActiveFocus()
                            }

                            Rectangle {
                                anchors.fill: parent
                                color: "transparent"
                                border.width: 1
                                border.color: contentField.activeFocus ? Apriell.Theme.retroText : Apriell.Theme.retroSecondary
                            }

                            Flickable {
                                id: contentFlick
                                anchors.fill: parent
                                anchors.margins: 8
                                clip: true
                                interactive: false
                                contentWidth: width
                                contentHeight: Math.max(height, contentField.implicitHeight)
                                boundsBehavior: Flickable.StopAtBounds

                                TextEdit {
                                    id: contentField
                                    width: contentFlick.width
                                    height: Math.max(implicitHeight, contentFlick.height)
                                    visible: panelWindow.formMode
                                    enabled: panelWindow.formMode && !panelWindow.formPending
                                    color: Apriell.Theme.retroText
                                    selectionColor: Apriell.Theme.retroHighlight
                                    selectedTextColor: Apriell.Theme.retroBackground
                                    font.family: "JetBrains Mono"
                                    font.pixelSize: 13
                                    wrapMode: TextEdit.WrapAnywhere
                                    Keys.priority: Keys.BeforeItem
                                    Keys.onPressed: event => panelWindow.handleFormKey(event)
                                    onCursorRectangleChanged: {
                                        if (cursorRectangle.y < contentFlick.contentY)
                                            contentFlick.contentY = cursorRectangle.y;
                                        else if (cursorRectangle.y + cursorRectangle.height > contentFlick.contentY + contentFlick.height)
                                            contentFlick.contentY = cursorRectangle.y + cursorRectangle.height - contentFlick.height;
                                    }
                                }

                                Text {
                                    text: "Body"
                                    color: Apriell.Theme.retroMuted
                                    font: contentField.font
                                    visible: !contentField.text
                                }
                            }
                        }
                    }
                }
            }

            Item {
                width: parent.width
                height: 32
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
                        model: panelWindow.formMode ? ["ctrl+1 title", "ctrl+2 category", "ctrl+3 body", "ctrl+s save", "esc cancel"] : ["↑↓ move", "↵ insert", "ctrl+n new", "ctrl+e edit", "del remove", "esc close"]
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

    Rectangle {
        x: toast.x + 3
        y: toast.y + 3
        width: toast.width
        height: toast.height
        visible: toast.visible
        opacity: toast.opacity
        color: Qt.rgba(0, 0, 0, 0.5)
    }

    Rectangle {
        id: toast
        x: panelWindow.width - width - 12
        y: 14
        width: feedbackText.implicitWidth + 24
        height: feedbackText.implicitHeight + 16
        visible: panelWindow.opened && opacity > 0
        opacity: panelWindow.feedback !== "" ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 160 } }
        color: Apriell.Theme.retroHighlight
        border.width: 2
        border.color: Apriell.Theme.retroHighlight
        Text {
            id: feedbackText
            x: 12
            y: 8
            text: panelWindow.feedback
            color: Apriell.Theme.retroBackground
            font.family: Apriell.Theme.retroFontFamily
            font.pixelSize: 13
        }
    }
}
