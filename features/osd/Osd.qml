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
        margins.bottom: 5
        implicitWidth: osd.onFocusedScreen ? Math.min(340, screen.width * 0.92) : 1
        implicitHeight: surface.implicitHeight + Apriell.Theme.retroShadowOffset
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        visible: osd.onFocusedScreen && (osd.shown || surface.opacity > 0.01)
        WlrLayershell.namespace: "apriell-osd"
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        HoverHandler {
            onHoveredChanged: osd.setPanelHovered(hovered)
        }

        Rectangle {
            x: surface.x + Apriell.Theme.retroShadowOffset
            y: surface.y + Apriell.Theme.retroShadowOffset
            width: surface.width
            height: surface.height
            color: Apriell.Theme.retroShadow
            opacity: surface.opacity
        }

        Rectangle {
            id: surface
            width: panel.width
            implicitHeight: rows.implicitHeight + 4
            height: implicitHeight
            y: osd.shown ? 0 : 14
            opacity: osd.shown ? 1 : 0
            color: Apriell.Theme.retroPanel
            border.width: Apriell.Theme.retroPanelOutline
            border.color: Apriell.Theme.retroHighlight

            Behavior on y {
                NumberAnimation { duration: 200; easing.type: Easing.OutCubic }
            }
            Behavior on opacity {
                NumberAnimation { duration: 160 }
            }

            Column {
                id: rows
                anchors.fill: parent
                anchors.topMargin: 2
                anchors.bottomMargin: 2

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
                    color: Apriell.Theme.retroDivider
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

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            hoverEnabled: true
            onEntered: osd.setZoneHovered(true)
            onExited: osd.setZoneHovered(false)
            onWheel: (event) => {
                Apriell.Audio.setVolume(Apriell.Audio.volume * 100 + (event.angleDelta.y > 0 ? 5 : -5));
                event.accepted = true;
            }
        }
    }
}
