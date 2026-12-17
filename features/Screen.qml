import Quickshell
import ".." as Apriell

Scope {
    id: root

    required property var modelData

    Apriell.Bar {
        modelData: root.modelData
    }

    Apriell.NotificationOverlay {
        modelData: root.modelData
    }

    Apriell.AppDrawer {
        modelData: root.modelData
    }

    Apriell.Osd {
        modelData: root.modelData
    }

    Apriell.ScreenshotSelector {
        modelData: root.modelData
    }

    Apriell.WallpaperPicker {
        modelData: root.modelData
    }

    Apriell.ClipboardPanel {
        modelData: root.modelData
    }

    Apriell.ClipboardPasteToast {
        modelData: root.modelData
    }

    Apriell.SnippetPanel {
        modelData: root.modelData
    }

    Apriell.SnippetToast {
        modelData: root.modelData
    }

    Apriell.PasswordPanel {
        modelData: root.modelData
    }

    Apriell.PasswordToast {
        modelData: root.modelData
    }

    Apriell.TranslatePanel {
        modelData: root.modelData
    }

    Apriell.EmojiPanel {
        modelData: root.modelData
    }

    Apriell.EmojiCopyToast {
        modelData: root.modelData
    }
}
