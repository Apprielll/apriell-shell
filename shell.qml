import "."
import "." as Apriell
import QtQuick
import Quickshell

ShellRoot {
    Component.onCompleted: {
        Apriell.ClipboardHistory.start();
    }

    WallpaperBackground {
    }

    Variants {
        model: Quickshell.screens

        Apriell.Screen {
        }

    }

}
