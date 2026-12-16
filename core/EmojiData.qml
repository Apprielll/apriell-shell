import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import ".." as Apriell
pragma Singleton

Singleton {
    id: root

    readonly property string helper: Qt.resolvedUrl("../helpers/EmojiData.py").toString().replace("file://", "")
    readonly property var categories: ["Recent", "Smileys", "Gestures", "Nature", "Food", "Activity", "Travel", "Objects", "Symbols"]
    property var entries: []
    property var recentValues: []
    property string error: ""
    property bool loaded: false
    property bool started: false
    property var pendingRecent: []
    property var pendingCopyRecent: []
    property string screenName: ""
    property bool opened: false
    property string feedback: ""
    property string feedbackScreen: ""
    property bool feedbackError: false
    property string copyingEmoji: ""
    property string copyingName: ""

    signal selectionFinished(string emoji, bool success)
    signal copyFinished(string emoji, bool success)

    function registerScreen(name) {
        if (!screenName && name)
            screenName = name;
    }

    function fallbackScreen() {
        const screens = Quickshell.screens;
        return screens && screens.length && screens[0].name ? screens[0].name : "";
    }

    function currentScreen() {
        const monitor = Hyprland.focusedMonitor;
        return monitor && monitor.name ? monitor.name : screenName || fallbackScreen();
    }

    function open(screen) {
        const target = screen || currentScreen();
        if (!target)
            return;
        screenName = target;
        opened = true;
        Apriell.PanelController.open(target + ":emoji");
    }

    function close() {
        opened = false;
        if (Apriell.PanelController.current === screenName + ":emoji")
            Apriell.PanelController.closeNow();
    }

    function toggle(screen) {
        if (opened && (!screen || screen === screenName))
            close();
        else
            open(screen);
    }

    function showFeedback(message, failed) {
        feedback = message;
        feedbackScreen = screenName;
        feedbackError = failed;
        feedbackTimer.restart();
    }

    function copy(emoji) {
        if (!loaded || copyProcess.running)
            return false;
        const item = entries.find(entry => entry.emoji === emoji);
        if (!item)
            return false;
        copyingEmoji = emoji;
        copyingName = item.name;
        pendingCopyRecent = [];
        copyProcess.command = ["python3", helper, "copy", emoji];
        copyProcess.running = true;
        return true;
    }

    function start() {
        if (started)
            return;
        started = true;
        catalogProcess.running = true;
        recentProcess.running = true;
    }

    function recentEntries() {
        const values = recentValues;
        const items = entries;
        return values.map(value => items.find(item => item.emoji === value)).filter(item => item !== undefined);
    }

    function forCategory(category) {
        if (category === "Recent")
            return recentEntries();
        return entries.filter(item => item.category === category);
    }

    function search(query, category) {
        const words = query.trim().toLowerCase().replace(/_/g, " ").split(/\s+/).filter(word => word.length > 0);
        if (!words.length)
            return forCategory(category || "Smileys");
        const source = entries;
        if (!source.length)
            return source;
        return source.filter(item => {
            const haystack = [item.name, item.code, ...item.keywords].join(" ").toLowerCase().replace(/_/g, " ");
            return words.every(word => haystack.includes(word));
        });
    }

    function select(emoji) {
        if (!loaded || selectionProcess.running || !entries.some(item => item.emoji === emoji))
            return false;
        selectedEmoji = emoji;
        pendingRecent = [];
        selectionProcess.command = ["python3", helper, "select", emoji];
        selectionProcess.running = true;
        return true;
    }

    property string selectedEmoji: ""

    IpcHandler {
        target: "emoji"
        function open() { root.open(); }
        function close() { root.close(); }
        function toggle() { root.toggle(); }
        function state(): string { return root.opened ? root.screenName : ""; }
    }

    Connections {
        target: Apriell.PanelController
        function onCurrentChanged() {
            if (root.opened && Apriell.PanelController.current !== root.screenName + ":emoji")
                root.opened = false;
        }
    }

    Timer {
        id: feedbackTimer
        interval: 1800
        onTriggered: root.feedback = ""
    }

    Process {
        id: catalogProcess
        command: ["python3", root.helper, "catalog"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const result = JSON.parse(text);
                    if (result.source === "github/gemoji" && result.version === "v4.1.0" && Array.isArray(result.items)) {
                        root.entries = result.items;
                        root.loaded = true;
                    }
                } catch (exception) {
                    root.entries = [];
                }
            }
        }
        onExited: (exitCode) => {
            if (exitCode !== 0 || !root.loaded)
                root.error = "Emoji catalog unavailable";
        }
    }

    Process {
        id: recentProcess
        command: ["python3", root.helper, "recent"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const values = JSON.parse(text);
                    if (Array.isArray(values))
                        root.recentValues = values;
                } catch (exception) {
                    root.error = "Recent emoji unavailable";
                }
            }
        }
        onExited: (exitCode) => {
            if (exitCode !== 0)
                root.error = "Recent emoji unavailable";
        }
    }

    Process {
        id: selectionProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const values = JSON.parse(text);
                    if (Array.isArray(values))
                        root.pendingRecent = values;
                } catch (exception) {
                    root.pendingRecent = [];
                }
            }
        }
        onExited: (exitCode) => {
            const success = exitCode === 0 && root.pendingRecent.length > 0 && root.pendingRecent[0] === root.selectedEmoji;
            if (success)
                root.recentValues = root.pendingRecent;
            else
                root.error = "Could not save recent emoji";
            root.selectionFinished(root.selectedEmoji, success);
            root.selectedEmoji = "";
        }
    }

    Process {
        id: copyProcess
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const values = JSON.parse(text);
                    if (Array.isArray(values))
                        root.pendingCopyRecent = values;
                } catch (exception) {
                    root.pendingCopyRecent = [];
                }
            }
        }
        onExited: (exitCode) => {
            const success = exitCode === 0 && root.pendingCopyRecent.length > 0 && root.pendingCopyRecent[0] === root.copyingEmoji;
            if (success) {
                root.recentValues = root.pendingCopyRecent;
                root.close();
                root.showFeedback("Copied " + root.copyingEmoji + "  " + root.copyingName, false);
            } else {
                root.error = "Could not copy emoji";
                root.showFeedback("Could not copy emoji", true);
            }
            root.copyFinished(root.copyingEmoji, success);
            root.copyingEmoji = "";
            root.copyingName = "";
        }
    }
}
