import QtQuick
import Quickshell
import Quickshell.Wayland
import ".." as Apriell

Variants {
    model: Quickshell.screens

    PanelWindow {
        required property var modelData
        screen: modelData
        anchors { top: true; left: true; right: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        exclusiveZone: 0
        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "qs-wallpaper-bg"
        color: Apriell.Theme.retroDesktop

        Item {
            id: stack
            anchors.fill: parent
            property int front: 0
            property int pending: -1

            function show(path) {
                const next = front === 0 ? 1 : 0;
                pending = next;
                (next === 0 ? image0 : image1).source = path ? "file://" + path : "";
            }

            Image {
                id: image0
                anchors.fill: parent
                asynchronous: true
                cache: true
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(modelData.width * modelData.devicePixelRatio,
                                    modelData.height * modelData.devicePixelRatio)
                opacity: stack.front === 0 ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 350 } }
                onStatusChanged: if (status === Image.Ready && stack.pending === 0) {
                    stack.front = 0;
                    stack.pending = -1;
                }
            }

            Image {
                id: image1
                anchors.fill: parent
                asynchronous: true
                cache: true
                fillMode: Image.PreserveAspectCrop
                sourceSize: Qt.size(modelData.width * modelData.devicePixelRatio,
                                    modelData.height * modelData.devicePixelRatio)
                opacity: stack.front === 1 ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 350 } }
                onStatusChanged: if (status === Image.Ready && stack.pending === 1) {
                    stack.front = 1;
                    stack.pending = -1;
                }
            }

            Connections {
                target: Apriell.Wallpaper
                function onShownChanged() { stack.show(Apriell.Wallpaper.shown); }
            }

            Component.onCompleted: stack.show(Apriell.Wallpaper.shown)
        }
    }
}
