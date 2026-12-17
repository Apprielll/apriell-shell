import "."
import "." as Apriell
import QtQuick
import Quickshell

ShellRoot {
    Component.onCompleted: {
        Apriell.EmojiData.start();
        Apriell.ClipboardHistory.start();
        Apriell.LockScreen.state;
    }

    WallpaperBackground {
    }

    Variants {
        model: Quickshell.screens

        Apriell.Screen {
        }

    }

}
