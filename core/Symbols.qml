import QtQuick
import Quickshell
import Quickshell.Io
import ".." as Apriell
pragma Singleton

Singleton {
    id: root

    readonly property string helper: Qt.resolvedUrl("../helpers/Symbols.py").toString().replace("file://", "")
    readonly property var categories: ["Recent", "Arrows", "Mathematics", "Currency", "Box Drawing", "Geometric", "Typography", "Technical", "Fractions", "Kaomoji"]
    property var entries: []
    property var recentValues: []
    property bool loaded: false
    property bool started: false
    property string error: ""
    property string targetAddress: ""
    property string actionPayload: ""
    property string actionName: ""
    property string actionSymbol: ""
    property string actionLabel: ""
    property var pendingRecent: []
    property bool actionOk: false

    function start() {
        if (started)
            return;
        started = true;
        catalogProcess.running = true;
        recentProcess.running = true;
    }

    function prepareTarget() {
        targetAddress = "";
        if (!targetProcess.running)
            targetProcess.running = true;
    }

    function recentEntries() {
        return recentValues.map(value => entries.find(item => item.symbol === value)).filter(item => item !== undefined);
    }

    function forCategory(category) {
        if (category === "Recent")
            return recentEntries();
        return entries.filter(item => item.category === category);
    }

    function search(query, category) {
        const words = query.trim().toLowerCase().replace(/_/g, " ").split(/\s+/).filter(word => word.length);
        if (!words.length)
            return forCategory(category || "Arrows");
        return entries.filter(item => {
            const haystack = [item.name, item.codepoint, item.category, ...item.aliases].join(" ").toLowerCase();
            return words.every(word => haystack.includes(word));
        });
    }

    function act(symbol, action) {
        if (!loaded || actionProcess.running || !entries.some(item => item.symbol === symbol))
            return false;
        if (action === "insert" && !targetAddress) {
            error = "Insert target unavailable; use Ctrl+C to copy";
            return false;
        }
        actionSymbol = symbol;
        actionLabel = entries.find(item => item.symbol === symbol).name;
        actionName = action;
        actionPayload = JSON.stringify({symbol: symbol, address: targetAddress});
        actionProcess.command = ["python3", helper, action];
        pendingRecent = [];
        actionOk = false;
        if (action === "insert")
            Apriell.EmojiData.close();
        actionProcess.running = true;
        return true;
    }

    Process {
        id: catalogProcess
        command: ["python3", root.helper, "catalog"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    if (Array.isArray(data.items)) {
                        root.entries = data.items;
                        root.loaded = true;
                    }
                } catch (exception) {
                    root.error = "Symbol catalog unavailable";
                }
            }
        }
        onExited: (exitCode) => {
            if (exitCode !== 0 || !root.loaded)
                root.error = "Symbol catalog unavailable";
        }
    }

    Process {
        id: recentProcess
        command: ["python3", root.helper, "recent"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const values = JSON.parse(text);
                    if (Array.isArray(values)) root.recentValues = values;
                } catch (exception) {
                    root.error = "Recent symbols unavailable";
                }
            }
        }
        onExited: (exitCode) => {
            if (exitCode !== 0) root.error = "Recent symbols unavailable";
        }
    }

    Process {
        id: targetProcess
        command: ["python3", root.helper, "target"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    root.targetAddress = /^0x[0-9a-fA-F]+$/.test(data.address) ? data.address : "";
                } catch (exception) {
                    root.targetAddress = "";
                }
            }
        }
    }

    Process {
        id: actionProcess
        stdinEnabled: true
        onStarted: write(root.actionPayload + "\n")
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const data = JSON.parse(text);
                    root.actionOk = !!data.ok;
                    root.pendingRecent = data.recent || [];
                } catch (exception) {
                    root.actionOk = false;
                }
            }
        }
        onExited: (exitCode) => {
            const success = exitCode === 0 && root.actionOk && root.pendingRecent.length && root.pendingRecent[0] === root.actionSymbol;
            if (success) {
                root.recentValues = root.pendingRecent;
                root.error = "";
                Apriell.EmojiData.close();
            } else {
                root.error = root.actionName === "insert" ? "Could not insert symbol" : "Could not copy symbol";
            }
            Apriell.EmojiData.showFeedback(success ? (root.actionName === "insert" ? "Inserted " : "Copied ") + root.actionSymbol + "  " + root.actionLabel : root.error, !success);
            root.actionPayload = "";
            root.actionSymbol = "";
        }
    }
}
