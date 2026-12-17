import QtQuick
import Quickshell
import Quickshell.Wayland
import "../.." as Apriell

PanelWindow {
    id: panelWindow

    required property var modelData
    readonly property string screenName: modelData ? modelData.name : "screen"
    readonly property bool opened: Apriell.ClipboardHistory.opened && Apriell.ClipboardHistory.screenName === screenName
    readonly property bool narrow: screen.width <= 640
    property var filteredEntries: []
    property var rowItems: []
    property int selectedIndex: 0
    property int selectedId: -1
    property string feedback: ""
    property bool panelShown: false
    property bool closing: false
    property bool qrMode: false
    property double clockNow: Date.now()

    screen: modelData
    anchors { top: true; left: true; bottom: true }
    implicitWidth: opened || closing ? screen.width : 1
    margins.top: Apriell.Theme.retroBarHeight
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    color: "transparent"
    visible: true
    WlrLayershell.namespace: "apriell-clipboard"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        enabled: panelWindow.opened
        onActivated: Apriell.ClipboardHistory.close()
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

    function kind(entry) {
        if (entry.mime.startsWith("image/"))
            return "Image";
        const value = entry.summary.trim();
        if (/^#(?:[0-9a-f]{3}|[0-9a-f]{6})$/i.test(value))
            return "Color";
        if (/^https?:\/\/\S+$/i.test(value))
            return "Link";
        if (/^(?:sudo|cd|ls|git|qs|python3?|npm|pnpm|yarn|docker|systemctl|hyprctl|pacman|curl|wget)(?:\s|$)/i.test(value))
            return "Command";
        return "Text";
    }

    function glyph(entry) {
        const value = kind(entry);
        return value === "Image" ? "IMG" : value === "Link" ? "URL" : value === "Color" ? "#" : value === "Command" ? "</>" : "TX";
    }

    function age(entry) {
        const seconds = Math.max(0, Math.floor(clockNow / 1000 - entry.created));
        if (seconds < 60)
            return seconds + "s";
        if (seconds < 3600)
            return Math.floor(seconds / 60) + "m";
        if (seconds < 86400)
            return Math.floor(seconds / 3600) + "h";
        return Math.floor(seconds / 86400) + "d";
    }

    function formatSize(size) {
        return size < 1024 ? size + " B" : size < 1048576 ? Math.round(size / 1024) + " KB" : (size / 1048576).toFixed(1) + " MB";
    }

    function selectedEntry() {
        return selectedIndex >= 0 && selectedIndex < filteredEntries.length ? filteredEntries[selectedIndex] : null;
    }

    function rebuild(reset) {
        const previous = reset ? -1 : selectedId;
        const oldIndex = selectedIndex;
        const query = searchField.text.trim();
        filteredEntries = Apriell.ClipboardHistory.entries.filter((entry) => fuzzy(query, entry.summary));
        const retained = filteredEntries.findIndex((entry) => entry.id === previous);
        selectedIndex = filteredEntries.length ? (retained >= 0 ? retained : reset ? 0 : Math.max(0, Math.min(oldIndex, filteredEntries.length - 1))) : -1;
        selectedId = selectedIndex >= 0 ? filteredEntries[selectedIndex].id : -1;
        if (qrMode && selectedId !== previous)
            Apriell.ClipboardHistory.loadQr(selectedId);
        const rows = [];
        if (!query && filteredEntries.some((entry) => entry.pinned))
            rows.push({section: "Pinned"});
        let recentStarted = false;
        filteredEntries.forEach((entry, index) => {
            if (!query && !entry.pinned && !recentStarted) {
                rows.push({section: "Recent"});
                recentStarted = true;
            }
            rows.push({entry: entry, index: index});
        });
        rowItems = rows;
        if (selectedId >= 0 && (selectedId !== previous || Apriell.ClipboardHistory.preview.id !== selectedId))
            previewTimer.restart();
    }

    function select(index) {
        if (index < 0 || index >= filteredEntries.length)
            return;
        if (selectedIndex === index && selectedId === filteredEntries[index].id)
            return;
        selectedIndex = index;
        selectedId = filteredEntries[index].id;
        if (qrMode)
            Apriell.ClipboardHistory.loadQr(selectedId);
        previewTimer.restart();
        Qt.callLater(scrollSelected);
    }

    function scrollSelected() {
        const row = rowItems.findIndex((item) => item.index === selectedIndex && item.entry);
        if (row < 0)
            return;
        let top = 4;
        for (let i = 0; i < row; i++)
            top += rowItems[i].section ? 27 : 38;
        if (top < listFlick.contentY)
            listFlick.contentY = top;
        else if (top + 38 > listFlick.contentY + listFlick.height)
            listFlick.contentY = top + 38 - listFlick.height;
    }

    function requestPaste() {
        const entry = selectedEntry();
        if (entry)
            Apriell.ClipboardHistory.pasteRequested(entry.id);
    }

    function removeSelected() {
        const entry = selectedEntry();
        if (entry)
            Apriell.ClipboardHistory.remove(entry.id);
    }

    function pinSelected() {
        const entry = selectedEntry();
        if (entry)
            Apriell.ClipboardHistory.setPinned(entry.id, !entry.pinned);
    }

    function showFeedback(message) {
        feedback = message;
        feedbackTimer.restart();
    }

    function toggleQr() {
        if (qrMode) {
            qrMode = false;
            Apriell.ClipboardHistory.clearQr();
        } else {
            qrMode = true;
            Apriell.ClipboardHistory.loadQr(selectedId);
        }
    }

    onOpenedChanged: {
        if (opened) {
            closeTimer.stop();
            closing = false;
            qrMode = false;
            searchField.text = "";
            selectedIndex = 0;
            selectedId = -1;
            rebuild(true);
            panelShown = true;
            Qt.callLater(() => searchField.forceActiveFocus());
        } else {
            closing = true;
            panelShown = false;
            closeTimer.restart();
            Apriell.ClipboardHistory.clearPreview();
            Apriell.ClipboardHistory.clearQr();
        }
    }

    Component.onCompleted: Apriell.ClipboardHistory.registerScreen(screenName)

    Connections {
        target: Apriell.ClipboardHistory
        function onEntriesChanged() { panelWindow.rebuild(false); }
        function onOperationFinished(action, identifier, success) {
            if (panelWindow.opened && success && action === "delete")
                panelWindow.showFeedback("Removed from history");
        }
    }

    Timer {
        id: previewTimer
        interval: 80
        onTriggered: {
            if (!panelWindow.opened)
                return;
            if (panelWindow.selectedId < 0) {
                Apriell.ClipboardHistory.clearPreview();
                return;
            }
            if (!Apriell.ClipboardHistory.loadPreview(panelWindow.selectedId))
                restart();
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

    Timer {
        interval: 30000
        running: panelWindow.opened
        repeat: true
        onTriggered: panelWindow.clockNow = Date.now()
    }

    Item {
        anchors.fill: parent
        visible: panelWindow.opened
        MouseArea {
            anchors.fill: parent
            onClicked: Apriell.ClipboardHistory.close()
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
                    y: 0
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
                        text: "Search clipboard history"
                        color: Apriell.Theme.retroMuted
                        font: searchField.font
                        visible: !searchField.text
                    }

                    Keys.onPressed: (event) => {
                        if (event.key === Qt.Key_Escape) {
                            Apriell.ClipboardHistory.close();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Q && (event.modifiers & Qt.ControlModifier)) {
                            panelWindow.toggleQr();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            panelWindow.requestPaste();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Delete) {
                            panelWindow.removeSelected();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_P && (event.modifiers & Qt.ControlModifier)) {
                            panelWindow.pinSelected();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up || (event.key === Qt.Key_Backtab)) {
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
                    text: searchField.text || Apriell.ClipboardHistory.entries.length ? panelWindow.filteredEntries.length + "/" + Apriell.ClipboardHistory.entries.length : ""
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
                    x: 0
                    y: 0
                    width: panelWindow.narrow ? parent.width : Math.round(parent.width / 2.1)
                    height: parent.height
                    visible: !panelWindow.narrow || !panelWindow.qrMode
                    clip: true
                    contentHeight: listColumn.implicitHeight + 4
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: listColumn
                        y: 4
                        width: listFlick.width
                        spacing: 0

                        Repeater {
                            id: listRepeater
                            model: panelWindow.rowItems

                            delegate: Item {
                                required property var modelData
                                width: listColumn.width
                                height: modelData.section ? 27 : 38

                                Text {
                                    x: 12
                                    y: 8
                                    text: modelData.section || ""
                                    visible: !!modelData.section
                                    color: Apriell.Theme.retroSecondary
                                    font.family: Apriell.Theme.retroFontFamily
                                    font.pixelSize: 11
                                    font.letterSpacing: 0.8
                                    font.capitalization: Font.AllUppercase
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    visible: !!modelData.entry
                                    color: modelData.entry && modelData.index === panelWindow.selectedIndex ? Apriell.Theme.retroHighlight : "transparent"
                                }

                                Rectangle {
                                    width: 3
                                    height: parent.height
                                    visible: !!modelData.entry
                                    color: modelData.entry && modelData.index === panelWindow.selectedIndex ? Apriell.Theme.retroBackground : Qt.rgba(222 / 255, 219 / 255, 210 / 255, 0.3)
                                }

                                Rectangle {
                                    x: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: 32
                                    height: 22
                                    visible: !!modelData.entry
                                    color: "transparent"
                                    border.width: 1
                                    border.color: modelData.entry && modelData.index === panelWindow.selectedIndex ? Apriell.Theme.retroBackground : Apriell.Theme.retroText
                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.entry ? panelWindow.glyph(modelData.entry) : ""
                                        color: parent.border.color
                                        font.family: Apriell.Theme.retroFontFamily
                                        font.pixelSize: 11
                                        font.bold: true
                                    }
                                }

                                Text {
                                    x: 54
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Math.max(0, parent.width - x - (modelData.entry && modelData.entry.pinned ? 75 : 52))
                                    text: modelData.entry ? modelData.entry.summary : ""
                                    visible: !!modelData.entry
                                    color: modelData.entry && modelData.index === panelWindow.selectedIndex ? Apriell.Theme.retroBackground : Apriell.Theme.retroText
                                    font.family: Apriell.Theme.retroFontFamily
                                    font.pixelSize: 13
                                    elide: Text.ElideRight
                                }

                                Text {
                                    anchors.right: parent.right
                                    anchors.rightMargin: 45
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "◆"
                                    visible: !!modelData.entry && !!modelData.entry.pinned
                                    color: modelData.entry && modelData.index === panelWindow.selectedIndex ? Apriell.Theme.retroBackground : "#f08a24"
                                    font.family: Apriell.Theme.retroFontFamily
                                    font.pixelSize: 11
                                }

                                Text {
                                    anchors.right: parent.right
                                    anchors.rightMargin: 12
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: modelData.entry ? panelWindow.age(modelData.entry) : ""
                                    visible: !!modelData.entry
                                    color: modelData.entry && modelData.index === panelWindow.selectedIndex ? Apriell.Theme.retroInverse : Apriell.Theme.retroSecondary
                                    font.family: Apriell.Theme.retroFontFamily
                                    font.pixelSize: 12
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    visible: !!modelData.entry
                                    hoverEnabled: true
                                    onEntered: panelWindow.select(modelData.index)
                                    onClicked: {
                                        panelWindow.select(modelData.index);
                                        if (!panelWindow.qrMode)
                                            panelWindow.requestPaste();
                                    }
                                }
                            }
                        }
                    }
                }

                Text {
                    anchors.top: parent.top
                    anchors.topMargin: 32
                    x: 12
                    width: listFlick.width - 24
                    horizontalAlignment: Text.AlignHCenter
                    text: Apriell.ClipboardHistory.error && !Apriell.ClipboardHistory.entries.length ? Apriell.ClipboardHistory.error : Apriell.ClipboardHistory.entries.length ? "No matches" : "Clipboard is empty"
                    visible: panelWindow.filteredEntries.length === 0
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
                    visible: !panelWindow.narrow || panelWindow.qrMode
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
                        readonly property var loaded: Apriell.ClipboardHistory.preview.id === (entry ? entry.id : -1) ? Apriell.ClipboardHistory.preview : ({})

                        Text {
                            width: parent.width
                            text: previewColumn.entry ? (panelWindow.qrMode ? "QR CODE · " : "") + panelWindow.kind(previewColumn.entry).toUpperCase() + " · " + panelWindow.age(previewColumn.entry).toUpperCase() + " AGO" + (previewColumn.entry.pinned ? " · PINNED" : "") + (panelWindow.kind(previewColumn.entry) === "Image" ? "" : " · " + previewColumn.entry.characters + " CHARS") : ""
                            color: Apriell.Theme.retroSecondary
                            font.family: Apriell.Theme.retroFontFamily
                            font.pixelSize: 11
                            font.letterSpacing: 0.8
                            visible: !!previewColumn.entry
                        }

                        Rectangle {
                            width: panelWindow.qrMode ? 120 : 112
                            height: 28
                            visible: !!previewColumn.entry
                            color: panelWindow.qrMode ? Apriell.Theme.retroHighlight : "transparent"
                            border.width: 1
                            border.color: Apriell.Theme.retroHighlight
                            Text {
                                anchors.centerIn: parent
                                text: panelWindow.qrMode ? "BACK TO TEXT" : "SHOW AS QR"
                                color: panelWindow.qrMode ? Apriell.Theme.retroBackground : Apriell.Theme.retroText
                                font.family: Apriell.Theme.retroFontFamily
                                font.pixelSize: 11
                            }
                            MouseArea { anchors.fill: parent; onClicked: panelWindow.toggleQr() }
                        }

                        Rectangle {
                            width: Math.min(290, parent.width)
                            height: width
                            visible: panelWindow.qrMode && Apriell.ClipboardHistory.qrPreview.id === (previewColumn.entry ? previewColumn.entry.id : -1) && !!Apriell.ClipboardHistory.qrPreview.path
                            color: "white"
                            Image {
                                anchors.fill: parent
                                source: Apriell.ClipboardHistory.qrPreview.path || ""
                                fillMode: Image.PreserveAspectFit
                                smooth: false
                                cache: false
                            }
                        }

                        Text {
                            width: parent.width
                            visible: panelWindow.qrMode && (!Apriell.ClipboardHistory.qrPreview.path || Apriell.ClipboardHistory.qrBusy)
                            text: !previewColumn.entry ? "Select a clipboard entry" : Apriell.ClipboardHistory.qrBusy ? "Generating QR locally..." : Apriell.ClipboardHistory.qrError || "QR preview unavailable"
                            color: Apriell.ClipboardHistory.qrError ? Apriell.Theme.retroHighlight : Apriell.Theme.retroSecondary
                            font.family: Apriell.Theme.retroFontFamily
                            font.pixelSize: 12
                            wrapMode: Text.Wrap
                        }

                        Text {
                            width: parent.width
                            visible: panelWindow.qrMode && !!Apriell.ClipboardHistory.qrPreview.path
                            text: "Generated locally · scan with another device"
                            color: Apriell.Theme.retroSecondary
                            font.family: Apriell.Theme.retroFontFamily
                            font.pixelSize: 11
                        }

                        Rectangle {
                            width: parent.width
                            height: 90
                            visible: !panelWindow.qrMode && !!previewColumn.entry && panelWindow.kind(previewColumn.entry) === "Color" && !!previewColumn.loaded.text
                            color: previewColumn.loaded.text || "transparent"
                            border.width: 2
                            border.color: Apriell.Theme.retroHighlight
                        }

                        Rectangle {
                            width: parent.width
                            height: 150
                            visible: !panelWindow.qrMode && !!previewColumn.entry && panelWindow.kind(previewColumn.entry) === "Image" && !!previewColumn.loaded.path
                            color: "transparent"
                            border.width: 2
                            border.color: Apriell.Theme.retroHighlight
                            Image {
                                anchors.fill: parent
                                anchors.margins: 2
                                source: previewColumn.loaded.path || ""
                                fillMode: Image.PreserveAspectFit
                                cache: false
                            }
                        }

                        Text {
                            width: parent.width
                            text: previewColumn.entry && panelWindow.kind(previewColumn.entry) === "Image" ? previewColumn.entry.mime + " · " + panelWindow.formatSize(previewColumn.entry.size) : previewColumn.loaded.text || ""
                            visible: !panelWindow.qrMode && !!previewColumn.entry && !!previewColumn.loaded.id
                            color: panelWindow.kind(previewColumn.entry || {mime: "", summary: ""}) === "Link" ? "#7fb0d4" : panelWindow.kind(previewColumn.entry || {mime: "", summary: ""}) === "Command" ? "#8fbf7a" : Apriell.Theme.retroText
                            font.family: "JetBrains Mono"
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            font.underline: !!previewColumn.entry && panelWindow.kind(previewColumn.entry) === "Link"
                            lineHeight: 1.55
                            lineHeightMode: Text.ProportionalHeight
                            wrapMode: Text.WrapAnywhere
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
                        model: ["↑↓ move", "↵ paste", "del remove", "ctrl+p pin", panelWindow.qrMode ? "ctrl+q text" : "ctrl+q QR", "esc close"]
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
