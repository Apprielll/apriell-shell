import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "../.." as Apriell

Scope {
    id: osd

    required property var modelData
    readonly property string screenName: modelData ? modelData.name : ""
    readonly property bool onFocusedScreen: Hyprland.focusedMonitor?.name === screenName

    property string lastChanged: "volume"
    property bool flashing: false
    property bool hoverOpen: false
    property bool panelHovered: false
    property bool zoneHovered: false
    property bool dragging: false
    property bool ready: false

    readonly property bool shown: flashing || hoverOpen || dragging
    readonly property bool showBoth: hoverOpen || dragging

    function flash(row) {
        lastChanged = row;
        flashing = true;
        if (!dragging)
            hideTimer.restart();
    }

    function updateHover() {
        if (panelHovered || zoneHovered) {
            leaveTimer.stop();
            hoverOpen = true;
        } else if (!dragging) {
            leaveTimer.restart();
        }
    }

    function setPanelHovered(value) {
        panelHovered = value;
        updateHover();
    }

    function setZoneHovered(value) {
        zoneHovered = value;
        updateHover();
    }

    function setDragging(value) {
        dragging = value;
        if (value) {
            leaveTimer.stop();
            return;
        }

        // A slider release ends the temporary hover session even if the
        // pointer is still geometrically over the panel. Otherwise
        // panelHovered keeps hoverOpen true indefinitely until the pointer
        // moves away.
        leaveTimer.restart();
        if (flashing)
            hideTimer.restart();
    }

    Timer {
        id: hideTimer
        interval: 1600
        onTriggered: osd.flashing = false
    }

    Timer {
        id: leaveTimer
        interval: 450
        onTriggered: osd.hoverOpen = false
    }

    Timer {
        interval: 800
        running: true
        onTriggered: osd.ready = true
    }

    Connections {
        target: Apriell.Audio
        function onChanged() { if (osd.ready) osd.flash("volume"); }
    }

    Connections {
        target: Apriell.Brightness
        function onChanged() { if (osd.ready) osd.flash("brightness"); }
    }

    PanelWindow {
        id: panel

        screen: osd.modelData
        anchors.bottom: true
        margins.bottom: 8
        implicitWidth: osd.onFocusedScreen ? Math.min(340, screen.width * 0.92) : 1
        implicitHeight: surface.implicitHeight
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        visible: osd.onFocusedScreen && (osd.shown || surface.opacity > 0.01)
        WlrLayershell.namespace: "apriell-osd"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        HoverHandler {
            onHoveredChanged: osd.setPanelHovered(hovered)
        }

        Rectangle {
            id: surface
            width: panel.width
            implicitHeight: rows.implicitHeight + 24
            y: osd.shown ? 0 : 14
            opacity: osd.shown ? 1 : 0
            color: Qt.rgba(10 / 255, 10 / 255, 10 / 255, 0.94)

            Behavior on y {
                NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
            }
            Behavior on opacity {
                NumberAnimation { duration: 160 }
            }

            Rectangle { x: 0; y: 0; width: parent.width; height: 1; color: Qt.rgba(1, 1, 1, 0.16) }
            Rectangle { x: 0; y: 0; width: 1; height: parent.height; color: Qt.rgba(1, 1, 1, 0.16) }
            Rectangle { x: parent.width - 1; y: 0; width: 1; height: parent.height; color: Qt.rgba(1, 1, 1, 0.16) }

            Column {
                id: rows
                anchors.fill: parent
                anchors.topMargin: 12
                anchors.bottomMargin: 12

                Apriell.OsdRow {
                    width: rows.width
                    visible: osd.showBoth || osd.lastChanged === "volume"
                    label: "VOLUME"
                    icon: Apriell.Audio.muted || Apriell.Audio.volume <= 0 ? "volumeMuted" : "volume"
                    value: Apriell.Audio.volume * 100
                    muted: Apriell.Audio.muted
                    canToggle: true
                    onSetValue: (value) => Apriell.Audio.setVolume(value)
                    onToggle: Apriell.Audio.toggleMute()
                    onDragChanged: (value) => osd.setDragging(value)
                }

                Rectangle {
                    width: rows.width - 20
                    height: 1
                    x: 10
                    color: Qt.rgba(1, 1, 1, 0.1)
                    visible: Apriell.Brightness.available && osd.showBoth
                }

                Apriell.OsdRow {
                    width: rows.width
                    visible: Apriell.Brightness.available && (osd.showBoth || osd.lastChanged === "brightness")
                    label: "BRIGHTNESS"
                    icon: "sun"
                    value: Apriell.Brightness.percent
                    onSetValue: (value) => Apriell.Brightness.set(value)
                    onDragChanged: (value) => osd.setDragging(value)
                }
            }
        }
    }

    PanelWindow {
        id: hotZone

        screen: osd.modelData
        anchors.bottom: true
        implicitWidth: Math.min(280, screen.width * 0.6)
        implicitHeight: 8
        exclusionMode: ExclusionMode.Ignore
        color: "#01000000"
        visible: osd.onFocusedScreen
        WlrLayershell.namespace: "apriell-osd-zone"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        HoverHandler {
            onHoveredChanged: osd.setZoneHovered(hovered)
        }

        WheelHandler {
            onWheel: (event) => {
                Apriell.Audio.setVolume(Apriell.Audio.volume * 100 + (event.angleDelta.y > 0 ? 5 : -5));
                event.accepted = true;
            }
        }
    }
}
