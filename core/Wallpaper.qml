import QtQuick
import Quickshell
import Quickshell.Io
import Qt.labs.folderlistmodel
import ".." as Apriell
pragma Singleton

Singleton {
    id: root

    readonly property string directory: Quickshell.env("HOME") + "/Pictures/Wallpapers"
    readonly property string statePath: Quickshell.env("HOME") + "/.local/state/apriell/wallpaper"
    readonly property string stateDirectory: Quickshell.env("HOME") + "/.local/state/apriell"
    property var files: []
    property string current: ""
    property string preview: ""
    property string screenName: ""
    property bool opened: false
    property bool folderReady: false
    property bool stateReady: false
    property string savedPath: ""
    readonly property string shown: preview || current

    function apply(path) {
        if (!path)
            return;
        current = path;
        preview = "";
        saveDirectory.command = ["mkdir", "-p", stateDirectory];
        saveDirectory.running = true;
    }

    function revert() {
        preview = "";
    }

    function toggle() {
        if (opened) {
            close(false);
            return;
        }
        const target = Quickshell.screens.find((screen) => screen.focused) || Quickshell.screens[0];
        if (!target || !files.length)
            return;
        screenName = target.name;
        if (Apriell.Launcher.opened)
            Apriell.Launcher.close();
        Apriell.Notifications.closeDrawer();
        Apriell.PanelController.open(screenName + ":wallpaper");
        opened = true;
    }

    function close(shouldApply) {
        if (shouldApply && files.length)
            apply(files[selected]);
        else
            revert();
        opened = false;
        if (Apriell.PanelController.current === screenName + ":wallpaper")
            Apriell.PanelController.closeNow();
    }

    property int selected: 0

    FolderListModel {
        id: folder
        folder: "file://" + root.directory
        nameFilters: ["*.png", "*.PNG", "*.jpg", "*.JPG", "*.jpeg", "*.JPEG", "*.webp", "*.WEBP"]
        showDirs: false
        sortField: FolderListModel.Name
        onStatusChanged: {
            if (status !== FolderListModel.Ready)
                return;
            const found = [];
            for (let i = 0; i < count; i++)
                found.push(get(i, "filePath"));
            root.files = found;
            root.folderReady = true;
            root.updateInitialWallpaper();
        }
    }

    FileView {
        id: stateFile
        path: root.statePath
        preload: true
        onLoaded: {
            root.savedPath = text().trim();
            root.stateReady = true;
            root.updateInitialWallpaper();
        }
        onLoadFailed: {
            root.stateReady = true;
            root.updateInitialWallpaper();
        }
    }

    function updateInitialWallpaper() {
        if (!folderReady || !stateReady)
            return;
        current = files.includes(savedPath) ? savedPath : (files.length ? files[0] : "");
    }

    Process {
        id: saveDirectory
        onExited: (exitCode) => {
            if (exitCode !== 0)
                return;
            stateFile.setText(root.current + "\n");
            stateFile.writeAdapter();
        }
    }

    IpcHandler {
        target: "wallpaper"
        function toggle(): void { root.toggle(); }
        function random(): void {
            if (!root.files.length)
                return;
            if (!root.opened)
                root.toggle();
            if (root.opened) {
                root.selected = Math.floor(Math.random() * root.files.length);
                root.preview = root.files[root.selected];
            }
        }
    }

    Connections {
        target: Apriell.PanelController
        function onCurrentChanged() {
            if (root.opened && Apriell.PanelController.current !== root.screenName + ":wallpaper") {
                root.opened = false;
                root.revert();
            }
        }
    }
}
