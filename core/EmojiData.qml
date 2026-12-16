import QtQuick
import Quickshell
import Quickshell.Io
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

    signal selectionFinished(string emoji, bool success)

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

}
