import QtQuick
import Quickshell
pragma Singleton

Singleton {
    id: root

    property string current: ""

    function open(name) {
        closer.stop();
        current = name;
    }

    function keep() {
        closer.stop();
    }

    function scheduleClose() {
        closer.restart();
    }

    function closeNow() {
        closer.stop();
        current = "";
    }

    Timer {
        id: closer

        interval: 200
        onTriggered: root.current = ""
    }

}
