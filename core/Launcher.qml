import QtQuick
import Quickshell
import Quickshell.Io
import ".." as Apriell
pragma Singleton

Singleton {
    id: root

    property string screenName: ""
    property bool opened: false

    function registerScreen(screen) {
        if (screenName === "" && screen)
            screenName = screen;
    }

    function fallbackScreen() {
        const screens = Quickshell.screens;
        return screens && screens.length > 0 && screens[0].name ? screens[0].name : "";
    }

    function toggle(screen) {
        const targetScreen = screen || screenName || fallbackScreen();
        if (!targetScreen)
            return;
        if (opened && screenName === targetScreen) {
            close();
            return;
        }
        screenName = targetScreen;
        opened = true;
        Apriell.PanelController.open(targetScreen + ":launcher");
    }

    function close() {
        opened = false;
        if (Apriell.PanelController.current === screenName + ":launcher")
            Apriell.PanelController.closeNow();
    }

    IpcHandler {
        target: "launcher"
        function toggle() { root.toggle(root.screenName); }
        function open() {
            const targetScreen = root.screenName || root.fallbackScreen();
            if (!targetScreen)
                return;
            root.screenName = targetScreen;
            root.opened = true;
            Apriell.PanelController.open(targetScreen + ":launcher");
        }
        function close() { root.close(); }
    }

    Connections {
        target: Apriell.PanelController
        function onCurrentChanged() {
            if (root.opened && Apriell.PanelController.current !== root.screenName + ":launcher")
                root.opened = false;
        }
    }
}
