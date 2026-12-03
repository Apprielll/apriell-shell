import QtQuick
import Quickshell
import Quickshell.Wayland
import "../.." as Apriell

PanelWindow {
    id: drawer

    required property var modelData
    readonly property string screenName: modelData ? modelData.name : "screen"
    readonly property bool opened: Apriell.Launcher.opened && Apriell.Launcher.screenName === screenName
    property string query: ""
    property int selectedIndex: 0
    property var visibleEntries: []
    property string mode: "apps"
    property string modeValue: ""
    property string feedback: ""
    property bool closing: false

    screen: modelData
    anchors { top: true; left: true; bottom: true }
    implicitWidth: opened || closing ? screen.width : 1
    margins.top: 30
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    color: "transparent"
    visible: true
    WlrLayershell.namespace: "apriell-app-drawer"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: opened ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    function category(entry) {
        if (entry.genericName)
            return entry.genericName;
        const categories = entry.categories || [];
        return categories.length ? String(categories[0]).replace(/([a-z])([A-Z])/g, "$1 $2") : "Application";
    }

    function fuzzy(text, needle) {
        let position = 0;
        const source = text.toLowerCase();
        for (const character of needle.toLowerCase()) {
            position = source.indexOf(character, position);
            if (position < 0)
                return false;
            position++;
        }
        return true;
    }

    function calculate(expression) {
        const source = expression.trim();
        if (!source || !/^[\d+\-*/().%\s^]+$/.test(source))
            return "…";
        try {
            const result = Function("'use strict'; return (" + source.replace(/\^/g, "**") + ");")();
            return Number.isFinite(result) ? String(result) : "…";
        } catch (error) {
            return "…";
        }
    }

    function refreshResults() {
        const value = query.trim();
        if (value.startsWith("=")) {
            mode = "calc";
            modeValue = calculate(value.slice(1));
            visibleEntries = [];
            return;
        }
        if (value.startsWith("!")) {
            mode = "run";
            modeValue = value.slice(1).trim();
            visibleEntries = [];
            return;
        }

        mode = "apps";
        modeValue = "";
        const entries = DesktopEntries.applications.values.filter((entry) => {
            return !entry.noDisplay && entry.name && fuzzy(entry.name + " " + category(entry), value);
        });
        if (value) {
            entries.sort((a, b) => Number(b.name.toLowerCase().startsWith(value.toLowerCase()))
                - Number(a.name.toLowerCase().startsWith(value.toLowerCase())));
        }
        visibleEntries = entries;
        selectedIndex = Math.min(selectedIndex, Math.max(0, entries.length - 1));
    }

    function open() {
        searchField.text = "";
        query = "";
        selectedIndex = 0;
        refreshResults();
        Qt.callLater(() => searchField.forceActiveFocus());
    }

    function close() {
        Apriell.Launcher.close();
    }

    function moveSelection(delta) {
        const count = mode === "apps" ? visibleEntries.length : 1;
        selectedIndex = Math.max(0, Math.min(count - 1, selectedIndex + delta));
        const rowTop = selectedIndex * 38 + (!query && mode === "apps" ? (selectedIndex < 3 ? 26 : 52) : 0);
        if (rowTop < listView.contentY)
            listView.contentY = rowTop;
        else if (rowTop + 38 > listView.contentY + listView.height)
            listView.contentY = rowTop + 38 - listView.height;
    }

    function launchSelected() {
        if (mode === "calc") {
            Quickshell.execDetached(["wl-copy", modeValue]);
            feedback = "Copied " + modeValue;
            feedbackTimer.restart();
            close();
            return;
        }
        if (mode === "run") {
            if (!modeValue.trim())
                return;
            Quickshell.execDetached(["foot", "-e", "sh", "-lc", modeValue]);
            feedback = "Run → " + modeValue;
            feedbackTimer.restart();
            close();
            return;
        }
        if (selectedIndex < 0 || selectedIndex >= visibleEntries.length)
            return;
        visibleEntries[selectedIndex].execute();
        close();
    }

    onOpenedChanged: {
        if (opened) {
            closeTimer.stop();
            closing = false;
            open();
        } else {
            closing = true;
            closeTimer.restart();
        }
    }
    Component.onCompleted: {
        Apriell.Launcher.registerScreen(screenName);
    }

    Rectangle {
        anchors.fill: parent
        color: "transparent"
        visible: drawer.opened

        TapHandler { onTapped: drawer.close() }
    }

    Rectangle {
        id: panel
        x: drawer.opened ? 0 : -width
        y: 0
        width: Math.min(340, drawer.screen.width * 0.92)
        height: drawer.height
        color: Qt.rgba(10 / 255, 10 / 255, 10 / 255, 0.94)
        border.width: 0
        clip: true

        Rectangle {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            width: 1
            color: Qt.rgba(1, 1, 1, 0.16)
        }

        Behavior on x {
            NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
        }

        Column {
            anchors.fill: parent
            spacing: 0

            Row {
                width: panel.width
                height: 43

                Text {
                    x: 14
                    text: ">"
                    color: Apriell.Theme.sub
                    font.family: Apriell.Theme.fontFamily
                    font.pixelSize: 13
                    anchors.verticalCenter: parent.verticalCenter
                }

                TextInput {
                    id: searchField
                    x: 36
                    width: parent.width - 92
                    height: parent.height
                    verticalAlignment: TextInput.AlignVCenter
                    color: "#ffffff"
                    selectionColor: "#ffffff"
                    selectedTextColor: Apriell.Theme.solid
                    font.family: Apriell.Theme.fontFamily
                    font.pixelSize: 12
                    clip: true
                    focus: drawer.opened
                    onTextChanged: {
                        drawer.query = text;
                        drawer.selectedIndex = 0;
                        listView.contentY = 0;
                        drawer.refreshResults();
                    }

                    Text {
                        anchors.fill: parent
                        verticalAlignment: Text.AlignVCenter
                        text: "Search apps · = calc · ! run"
                        color: "#4a4a4a"
                        font: searchField.font
                        visible: !searchField.text
                    }

                    Keys.onPressed: (event) => {
                        if (event.key === Qt.Key_Escape) {
                            drawer.close();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                            drawer.launchSelected();
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Tab && event.modifiers & Qt.ShiftModifier) {
                            drawer.moveSelection(-1);
                            event.accepted = true;
                        } else if ([Qt.Key_Down, Qt.Key_Tab].includes(event.key)) {
                            drawer.moveSelection(1);
                            event.accepted = true;
                        } else if (event.key === Qt.Key_Up || (event.key === Qt.Key_Tab && event.modifiers & Qt.ShiftModifier)) {
                            drawer.moveSelection(-1);
                            event.accepted = true;
                        }
                    }
                }

                Text {
                    x: parent.width - 56
                    width: 44
                    text: drawer.mode === "apps" ? drawer.visibleEntries.length + "/" + DesktopEntries.applications.values.filter((entry) => !entry.noDisplay).length : ""
                    color: Apriell.Theme.sub
                    font.family: Apriell.Theme.fontFamily
                    font.pixelSize: 10
                    horizontalAlignment: Text.AlignRight
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            Rectangle { width: panel.width; height: 1; color: Qt.rgba(1, 1, 1, 0.1) }

            Flickable {
                id: listView
                width: panel.width
                height: panel.height - 74
                contentHeight: rows.implicitHeight + 8
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: rows
                    width: listView.width
                    y: 4

                    Text {
                        visible: drawer.mode === "apps" && !drawer.query && drawer.visibleEntries.length > 0
                        text: "RECENT"
                        color: Apriell.Theme.sub
                        font.family: Apriell.Theme.fontFamily
                        font.pixelSize: 10
                        font.letterSpacing: 0.8
                        leftPadding: 12
                        topPadding: 6
                        bottomPadding: 4
                    }

                    Repeater {
                        id: recentRows
                        model: drawer.visibleEntries.length > 0 && drawer.mode === "apps" ? Math.min(3, drawer.visibleEntries.length) : 0
                        delegate: drawerRow
                    }

                    Text {
                        visible: drawer.mode === "apps" && !drawer.query && drawer.visibleEntries.length > 3
                        text: "APPS"
                        color: Apriell.Theme.sub
                        font.family: Apriell.Theme.fontFamily
                        font.pixelSize: 10
                        font.letterSpacing: 0.8
                        leftPadding: 12
                        topPadding: 6
                        bottomPadding: 4
                    }

                    Repeater {
                        id: appRows
                        model: drawer.mode === "apps" && !drawer.query ? Math.max(0, drawer.visibleEntries.length - 3) : 0
                        delegate: drawerRow
                    }

                    Repeater {
                        model: drawer.mode === "apps" && drawer.query ? drawer.visibleEntries.length : 0
                        delegate: drawerRow
                    }

                    Rectangle {
                        visible: drawer.mode === "calc" || drawer.mode === "run"
                        width: rows.width
                        height: 38
                        color: drawer.selectedIndex === 0 ? "#ffffff" : "transparent"
                        Row {
                            anchors.fill: parent
                            Rectangle { width: 3; height: parent.height; color: drawer.selectedIndex === 0 ? Apriell.Theme.solid : Qt.rgba(1, 1, 1, 0.3) }
                            Text {
                                width: rows.width - 126
                                height: parent.height
                                leftPadding: 8
                                verticalAlignment: Text.AlignVCenter
                                text: drawer.mode === "calc" ? drawer.modeValue : (drawer.modeValue || "command")
                                color: drawer.selectedIndex === 0 ? Apriell.Theme.solid : Apriell.Theme.text
                                font.family: Apriell.Theme.fontFamily
                                font.pixelSize: 12
                                elide: Text.ElideRight
                            }
                            Text {
                                x: rows.width - 114
                                width: 106
                                height: parent.height
                                text: drawer.mode === "calc" ? "Calculator · ↵ copy" : "Run in foot"
                                color: drawer.selectedIndex === 0 ? "#2a2a2a" : Apriell.Theme.sub
                                font.family: Apriell.Theme.fontFamily
                                font.pixelSize: 9
                                horizontalAlignment: Text.AlignRight
                                verticalAlignment: Text.AlignVCenter
                                elide: Text.ElideRight
                            }
                        }
                    }

                    Text {
                        visible: drawer.mode === "apps" && drawer.visibleEntries.length === 0
                        text: "No matches"
                        color: Apriell.Theme.sub
                        font.family: Apriell.Theme.fontFamily
                        font.pixelSize: 12
                        leftPadding: 10
                        topPadding: 14
                    }
                }
            }

            Rectangle { width: panel.width; height: 1; color: Qt.rgba(1, 1, 1, 0.1) }

            Row {
                width: panel.width
                height: 29
                Text { x: 12; text: "↑↓ move"; color: Apriell.Theme.sub; font.family: Apriell.Theme.fontFamily; font.pixelSize: 10 }
                Text { x: 91; text: "↵ launch"; color: Apriell.Theme.sub; font.family: Apriell.Theme.fontFamily; font.pixelSize: 10 }
                Text { x: 179; text: "esc close"; color: Apriell.Theme.sub; font.family: Apriell.Theme.fontFamily; font.pixelSize: 10 }
            }
        }
    }

    Rectangle {
        visible: drawer.feedback !== ""
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 10
        anchors.rightMargin: 12
        width: Math.min(340, toastText.implicitWidth + 24)
        height: toastText.implicitHeight + 18
        color: "#111111"
        border.color: Qt.rgba(1, 1, 1, 0.16)
        z: 2

        Text {
            id: toastText
            anchors.centerIn: parent
            width: Math.min(316, implicitWidth)
            text: drawer.feedback
            color: Apriell.Theme.text
            font.family: Apriell.Theme.fontFamily
            font.pixelSize: 11
            elide: Text.ElideRight
        }
    }

    Timer {
        id: feedbackTimer
        interval: 2200
        onTriggered: drawer.feedback = ""
    }

    Timer {
        id: closeTimer
        interval: 220
        onTriggered: drawer.closing = false
    }

    Component {
        id: drawerRow
        Rectangle {
            required property int index
            readonly property int entryIndex: parent === recentRows ? index : (drawer.query ? index : index + 3)
            readonly property var entry: drawer.visibleEntries[entryIndex]
            width: rows.width
            height: 38
            color: entryIndex === drawer.selectedIndex ? "#ffffff" : "transparent"

            Row {
                anchors.fill: parent
                Rectangle {
                    width: 3
                    height: parent.height
                    color: entryIndex === drawer.selectedIndex ? Apriell.Theme.solid : Qt.rgba(1, 1, 1, 0.3)
                }
                Rectangle {
                    x: 11; y: 9
                    width: 22; height: 20
                    color: "transparent"
                    border.width: 1
                    border.color: entryIndex === drawer.selectedIndex ? Qt.rgba(0, 0, 0, 0.5) : Qt.rgba(1, 1, 1, 0.3)
                    Text {
                        anchors.fill: parent
                        text: entry ? entry.name.trim().split(/\s+/).map((part) => part[0]).join("").slice(0, 2).toUpperCase() : "?"
                        color: entryIndex === drawer.selectedIndex ? Apriell.Theme.solid : Apriell.Theme.text
                        font.family: Apriell.Theme.fontFamily
                        font.pixelSize: 9
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }
                }
                Text {
                    x: 43
                    width: parent.width - 128
                    height: parent.height
                    text: entry ? entry.name : ""
                    color: entryIndex === drawer.selectedIndex ? Apriell.Theme.solid : Apriell.Theme.text
                    font.family: Apriell.Theme.fontFamily
                    font.pixelSize: 12
                    verticalAlignment: Text.AlignVCenter
                    elide: Text.ElideRight
                }
                Text {
                    width: 78
                    height: parent.height
                    text: entry ? drawer.category(entry) : ""
                    color: entryIndex === drawer.selectedIndex ? "#2a2a2a" : Apriell.Theme.sub
                    font.family: Apriell.Theme.fontFamily
                    font.pixelSize: 10
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideRight
                }
            }

            HoverHandler { onHoveredChanged: if (hovered) drawer.selectedIndex = entryIndex }
            TapHandler { onTapped: { drawer.selectedIndex = entryIndex; drawer.launchSelected(); } }
        }
    }

}
