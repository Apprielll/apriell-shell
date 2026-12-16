import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.UPower
import "../../components"
import "../.." as Apriell
import "." as Topbar

PanelWindow {
    id: bar

    required property var modelData
    readonly property string scope: (screen ? screen.name : "screen") + ":"
    readonly property var focused: Hyprland.activeToplevel
    readonly property var workspace: Hyprland.focusedWorkspace
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var wifiDevice: Networking.devices.values.find((d) => {
        return d.type === DeviceType.Wifi;
    })
    readonly property var ethernetDevice: Networking.devices.values.find((d) => {
        return d.type === DeviceType.Wired;
    })
    readonly property bool ethernetConnected: !!ethernetDevice && ethernetDevice.connected
    readonly property var activeNetwork: wifiDevice ? wifiDevice.networks.values.find((n) => {
        return n.connected;
    }) : null
    readonly property var battery: UPower.displayDevice
    readonly property int batteryLevel: battery && battery.ready ? Math.max(0, Math.min(100, Math.round(battery.percentage * 100))) : 0
    readonly property bool charging: battery && battery.state === UPowerDeviceState.Charging
    readonly property bool lowBattery: batteryLevel <= 15 && !charging
    property string publicIp: ""
    property int windowPid: 0
    property var pendingWifi: null
    property string wifiPassword: ""
    property string designCapacity: ""
    readonly property real batteryHealthPercentage: {
        const fullCapacity = battery && battery.ready ? battery.energyCapacity : 0;
        const design = Number(designCapacity);
        return fullCapacity > 0 && design > 0 ? Math.max(0, Math.min(100, fullCapacity / design * 100)) : 0;
    }
    readonly property var batteryRows: [["Charge", batteryLevel + "%"], [charging ? "Time to full" : "Time remaining", duration(battery && battery.ready ? charging ? battery.timeToFull : battery.timeToEmpty : 0)], ["Full capacity", battery && battery.ready && battery.energyCapacity > 0 ? battery.energyCapacity.toFixed(1) + (designCapacity ? " / " + designCapacity : "") + " Wh" : "n/a"]]
    readonly property var events: Apriell.CalendarData.events
    readonly property var manualEvents: Apriell.CalendarData.manualEvents
    property string selectedDay: dateKey(new Date())
    property int month: new Date().getMonth()
    property int year: new Date().getFullYear()
    property int page: 0
    property bool confirmKill: false
    property string powerAction: ""
    readonly property date lastSync: Apriell.CalendarData.lastSync
    readonly property var holidays: ({
        "2026-01-01": "Tahun Baru 2026",
        "2026-01-16": "Isra Mi’raj",
        "2026-02-16": "Cuti Bersama Imlek",
        "2026-02-17": "Tahun Baru Imlek",
        "2026-03-18": "Cuti Bersama Nyepi",
        "2026-03-19": "Hari Raya Nyepi",
        "2026-03-20": "Cuti Bersama Idul Fitri",
        "2026-03-21": "Idul Fitri 1447 H",
        "2026-03-22": "Idul Fitri 1447 H",
        "2026-03-23": "Cuti Bersama Idul Fitri",
        "2026-03-24": "Cuti Bersama Idul Fitri",
        "2026-04-03": "Wafat Yesus Kristus",
        "2026-05-01": "Hari Buruh",
        "2026-05-14": "Kenaikan Yesus Kristus",
        "2026-05-27": "Idul Adha 1447 H",
        "2026-05-28": "Cuti Bersama Idul Adha",
        "2026-05-31": "Hari Raya Waisak",
        "2026-06-01": "Hari Lahir Pancasila",
        "2026-06-16": "Tahun Baru Islam 1448 H",
        "2026-08-17": "Hari Kemerdekaan RI",
        "2026-08-25": "Maulid Nabi Muhammad",
        "2026-12-24": "Cuti Bersama Natal",
        "2026-12-25": "Hari Raya Natal",
        "2027-01-01": "Tahun Baru 2027"
    })

    function dateKey(d) {
        return d.getFullYear() + "-" + String(d.getMonth() + 1).padStart(2, "0") + "-" + String(d.getDate()).padStart(2, "0");
    }

    function dayEvents(key) {
        return events.concat(manualEvents).filter((e) => {
            return dateKey(new Date(e.start)) === key;
        }).sort((a, b) => {
            return new Date(a.start) - new Date(b.start);
        });
    }

    function allDayEvents() {
        const start = new Date();
        start.setHours(0, 0, 0, 0);
        const limit = new Date(+start + 90 * 8.64e+07);
        let result = events.concat(manualEvents).filter((e) => {
            return new Date(e.end) > new Date() && new Date(e.start) < limit;
        });
        Object.keys(holidays).forEach((k) => {
            const d = new Date(k + "T00:00:00");
            if (d >= start && d < limit && !result.some((e) => {
                return dateKey(new Date(e.start)) === k && e.kind === "holiday";
            }))
                result.push({
                "id": "holiday-" + k,
                "title": holidays[k],
                "start": k + "T00:00:00",
                "end": k + "T23:59:00",
                "allDay": true,
                "kind": "holiday"
            });

        });
        return result.sort((a, b) => {
            return new Date(a.start) - new Date(b.start);
        }).slice(0, 6);
    }

    function selectedItems() {
        const result = dayEvents(selectedDay);
        if (holidays[selectedDay] && !result.some((e) => {
            return e.kind === "holiday";
        }))
            result.unshift({
            "id": "holiday-" + selectedDay,
            "title": holidays[selectedDay],
            "start": selectedDay + "T00:00:00",
            "end": selectedDay + "T23:59:00",
            "allDay": true,
            "kind": "holiday"
        });

        return result;
    }

    function addEvent(title, day, time) {
        if (!title.trim() || !/^\d{4}-\d{2}-\d{2}$/.test(day))
            return ;

        const start = new Date(day + "T" + (time || "09:00") + ":00");
        if (isNaN(+start))
            return ;

        Apriell.CalendarData.addEvent({
            "id": "m" + Date.now(),
            "title": title.trim(),
            "start": start.toISOString(),
            "end": new Date(+start + 3.6e+06).toISOString(),
            "allDay": false,
            "kind": "manual"
        });
        selectedDay = day;
    }

    function removeEvent(id) {
        Apriell.CalendarData.removeEvent(id);
    }

    function dispatchWorkspace(id) {
        const ws = Hyprland.workspaces.values.find((w) => {
            return w.id === id;
        });
        if (ws)
            ws.activate();
        else
            dispatchHyprland("workspace " + id, "hl.dsp.focus({ workspace = \"" + id + "\" })");
    }

    function dispatchHyprland(classic, lua) {
        if (Hyprland.usingLua)
            Quickshell.execDetached(["hyprctl", "dispatch", lua]);
        else
            Hyprland.dispatch(classic);
    }

    function moveWindowTo(id) {
        if (Hyprland.usingLua) {
            Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.window.move({ workspace = \"" + id + "\", follow = true })"]);
        } else {
            Hyprland.dispatch("movetoworkspace " + id);
            Hyprland.dispatch("workspace " + id);
        }
        Apriell.PanelController.closeNow();
    }

    function openWindowMenu() {
        if (!focused)
            return ;

        confirmKill = false;
        page = Math.floor(((focused.workspace ? focused.workspace.id : 1) - 1) / 5);
        windowPid = 0;
        Hyprland.refreshToplevels();
        pidProcess.running = true;
        Apriell.PanelController.open(scope + "win");
    }

    function doPower() {
        if (powerAction === "restart")
            Quickshell.execDetached(["systemctl", "reboot"]);
        else if (powerAction === "shutdown")
            Quickshell.execDetached(["systemctl", "poweroff"]);
        else if (powerAction === "logout")
            dispatchHyprland("exit", "hl.dsp.exit()");
        powerAction = "";
        Apriell.PanelController.closeNow();
    }

    function doKill() {
        const pid = Number(windowPid);
        if (pid > 0)
            Quickshell.execDetached(["kill", "-9", String(pid)]);

        confirmKill = false;
        Apriell.PanelController.closeNow();
    }

    function duration(seconds) {
        if (!seconds || seconds <= 0)
            return "—";

        const minutes = Math.round(seconds / 60);
        return minutes < 60 ? minutes + " min" : Math.floor(minutes / 60) + "h " + minutes % 60 + "m";
    }

    screen: modelData
    implicitHeight: Apriell.Theme.retroBarHeight
    color: Apriell.Theme.retroBackground
    onActiveNetworkChanged: {
        if (activeNetwork && !ipProcess.running)
            ipProcess.running = true;

    }
    onFocusedChanged: {
        if (focused)
            Hyprland.refreshToplevels();

    }

    anchors {
        top: true
        left: true
        right: true
    }

    Process {
        id: ipProcess

        command: ["curl", "-fsS", "--max-time", "5", "https://api.ipify.org"]

        stdout: StdioCollector {
            onStreamFinished: bar.publicIp = text.trim()
        }

    }

    Process {
        id: pidProcess

        command: ["hyprctl", "-j", "activewindow"]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    bar.windowPid = Number(JSON.parse(text).pid || 0);
                } catch (e) {
                    bar.windowPid = 0;
                    console.warn("topbar: could not read the focused window PID", e);
                }
            }
        }

    }

    Process {
        id: batteryInfoProcess

        command: ["python3", Qt.resolvedUrl("../../helpers/BatteryHelper.py").toString().replace("file://", "")]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const info = JSON.parse(this.text.trim());
                    bar.designCapacity = info.designCapacity || "";
                } catch (error) {
                    console.warn("topbar: invalid battery metadata", error);
                }
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (this.text.trim())
                    console.warn("topbar: battery metadata helper: " + this.text.trim());

            }
        }

    }

    Timer {
        id: scanBtStop

        interval: 8000
        onTriggered: {
            if (bar.adapter)
                bar.adapter.discovering = false;

        }
    }

    Timer {
        id: scanWifiStop

        interval: 6000
        onTriggered: {
            if (bar.wifiDevice)
                bar.wifiDevice.scannerEnabled = false;

        }
    }

    Timer {
        id: ipTimer

        interval: 600000
        repeat: true
        running: true
        onTriggered: {
            if (bar.activeNetwork)
                ipProcess.running = true;

        }
    }

    Rectangle {
        height: 2
        color: Apriell.Theme.retroHighlight

        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }

    }

    Row {
        spacing: 6

        anchors {
            left: parent.left
            verticalCenter: parent.verticalCenter
            leftMargin: 2
        }

        Rectangle {
            width: 32
            height: 24
            color: launcherHover.hovered ? Apriell.Theme.retroHighlight : "transparent"

            Icon {
                anchors.centerIn: parent
                name: "grid"
                stroke: launcherHover.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
            }

            HoverHandler { id: launcherHover }
            TapHandler { onTapped: Apriell.Launcher.toggle(bar.modelData.name) }
        }

        Item {
            width: 142
            height: 24

            Rectangle {
                x: 4
                width: 132
                height: 24
                color: "transparent"
                border.width: 1
                border.color: Apriell.Theme.retroHighlight

                Row {
                    anchors.centerIn: parent
                    spacing: 2

                    Repeater {
                        model: 5

                        delegate: Rectangle {
                            required property int index
                            readonly property int number: Math.floor(((bar.workspace ? bar.workspace.id : 1) - 1) / 5) * 5 + index + 1
                            readonly property var ws: Hyprland.workspaces.values.find((w) => {
                                return w.id === number;
                            })
                            readonly property bool active: bar.workspace && bar.workspace.id === number

                            width: 24
                            height: 20
                            y: 2
                            color: active || workspaceHover.hovered ? Apriell.Theme.retroHighlight : "transparent"
                            opacity: ws ? 1 : 0.5

                            Text {
                                anchors.centerIn: parent
                                text: parent.number
                                color: parent.active || workspaceHover.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroSecondary
                                font.family: Apriell.Theme.retroFontFamily
                                font.pixelSize: Apriell.Theme.retroFontSize
                                font.weight: parent.active ? Font.Bold : Font.Normal
                            }

                            HoverHandler {
                                id: workspaceHover
                            }

                            TapHandler {
                                onTapped: bar.dispatchWorkspace(parent.number)
                            }
                        }
                    }
                }
            }
        }

        Pill {
            id: windowPill

            implicitWidth: Math.min(316, windowText.implicitWidth + 16)
            color: Apriell.PanelController.current === bar.scope + "win" || titleHover.hovered ? Apriell.Theme.retroHighlight : "transparent"
            onClicked: Apriell.PanelController.current === bar.scope + "win" ? Apriell.PanelController.closeNow() : bar.openWindowMenu()

            Text {
                id: windowText

                width: Math.min(300, implicitWidth)
                text: bar.focused ? bar.focused.title + (bar.focused.appId ? " — " + bar.focused.appId : "") : "Desktop"
                color: Apriell.PanelController.current === bar.scope + "win" || titleHover.hovered ? Apriell.Theme.retroInverse : bar.focused ? Apriell.Theme.retroText : Apriell.Theme.retroSecondary
                font.family: Apriell.Theme.retroFontFamily
                font.pixelSize: Apriell.Theme.retroFontSize
                elide: Text.ElideRight
            }

            HoverHandler {
                id: titleHover
            }

        }

    }

    Pill {
        id: clockPill

        anchors.centerIn: parent
        panel: bar.scope + "cal"
        onClicked: {
            if (Apriell.PanelController.current === bar.scope + "cal") {
                Apriell.PanelController.closeNow();
            } else {
                const d = new Date();
                bar.year = d.getFullYear();
                bar.month = d.getMonth();
                bar.selectedDay = bar.dateKey(d);
                Apriell.PanelController.open(bar.scope + "cal");
            }
        }

        Icon {
            name: "calendar"
            stroke: clockPill.foreground
        }

        Text {
            text: Qt.formatDateTime(clock.date, "ddd dd MMM · HH:mm")
            color: clockPill.foreground
            font.family: Apriell.Theme.retroFontFamily
            font.pixelSize: Apriell.Theme.retroFontSize
            font.weight: Font.DemiBold
        }

        Rectangle {
            id: liveEventIndicator

            visible: bar.events.concat(bar.manualEvents).some((e) => {
                return new Date(e.start) <= new Date() && new Date(e.end) > new Date();
            })
            width: 6
            height: 6
            color: clockPill.foreground

            SequentialAnimation on opacity {
                running: liveEventIndicator.visible
                loops: Animation.Infinite

                NumberAnimation {
                    to: 0.25
                    duration: 800
                }

                NumberAnimation {
                    to: 1
                    duration: 800
                }

            }

        }

        SystemClock {
            id: clock

            precision: SystemClock.Seconds
        }

    }

    Row {
        spacing: 6

        anchors {
            right: parent.right
            verticalCenter: parent.verticalCenter
            rightMargin: 4
        }

        Pill {
            id: notificationPill

            color: Apriell.Notifications.unreadCount > 0 && !Apriell.Notifications.dnd || hovered ? Apriell.Theme.retroHighlight : "transparent"
            onClicked: {
                if (Apriell.Notifications.drawerOpen)
                    Apriell.Notifications.closeDrawer();
                else
                    Apriell.Notifications.openDrawer(bar.scope);
            }

            Icon {
                name: "bell"
                stroke: Apriell.Notifications.unreadCount > 0 && !Apriell.Notifications.dnd || notificationPill.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
            }

            Text {
                text: Apriell.Notifications.dnd ? "DND" : Apriell.Notifications.unreadCount
                color: Apriell.Notifications.unreadCount > 0 && !Apriell.Notifications.dnd || notificationPill.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
                font.family: Apriell.Theme.retroFontFamily
                font.pixelSize: Apriell.Theme.retroFontSize
                font.weight: Apriell.Notifications.unreadCount > 0 && !Apriell.Notifications.dnd ? Font.Bold : Font.Normal
            }
        }

        Pill {
            id: btPill

            panel: bar.scope + "bt"
            isOff: !bar.adapter || !bar.adapter.enabled
            onClicked: {
                if (bar.adapter)
                    bar.adapter.enabled = !bar.adapter.enabled;

            }

            Row {
                spacing: 2

                Item {
                    visible: bar.adapter && bar.adapter.devices.values.some((d) => {
                        return d.connected;
                    })
                    width: visible ? 3 : 0
                    height: 14

                    Rectangle {
                        anchors.centerIn: parent
                        width: 3
                        height: 3
                        color: btPill.foreground
                    }

                }

                Icon {
                    name: "bluetooth"
                    stroke: btPill.foreground
                }

                Item {
                    visible: bar.adapter && bar.adapter.devices.values.some((d) => {
                        return d.connected;
                    })
                    width: visible ? 3 : 0
                    height: 14

                    Rectangle {
                        anchors.centerIn: parent
                        width: 3
                        height: 3
                        color: btPill.foreground
                    }

                }

            }

            Text {
                text: bar.adapter && bar.adapter.enabled ? "On" : "Off"
                color: btPill.foreground
                font.family: Apriell.Theme.retroFontFamily
                font.pixelSize: Apriell.Theme.retroFontSize
            }

        }

        Pill {
            id: wifiPill

            panel: bar.scope + "net"
            isOff: !Networking.wifiEnabled
            onClicked: Networking.wifiEnabled = !Networking.wifiEnabled

            Icon {
                name: "wifi"
                stroke: wifiPill.foreground
            }

            Text {
                text: bar.activeNetwork ? Math.round(bar.activeNetwork.signalStrength * 100) + "%" : Networking.wifiEnabled ? "No link" : "Off"
                color: wifiPill.foreground
                font.family: Apriell.Theme.retroFontFamily
                font.pixelSize: Apriell.Theme.retroFontSize
            }

        }

        Pill {
            id: batteryPill

            panel: bar.scope + "bat"
            visible: bar.battery && bar.battery.isLaptopBattery
            onClicked: Apriell.PanelController.open(bar.scope + "bat")
            onHoveredChanged: batteryIcon.requestPaint()

            Canvas {
                id: batteryIcon

                function paintBattery() {
                    const c = getContext("2d");
                    c.reset();
                    c.strokeStyle = bar.lowBattery && !batteryPill.hovered ? Apriell.Theme.retroAlert : batteryPill.foreground;
                    c.fillStyle = c.strokeStyle;
                    c.lineWidth = 1.4;
                    c.strokeRect(1, 2, 14, 10);
                    c.fillRect(15, 5, 2, 4);
                    c.fillRect(3, 4, Math.max(0, bar.batteryLevel / 100 * 10), 6);
                    if (bar.charging) {
                        c.fillStyle = batteryPill.foreground;
                        c.strokeStyle = batteryPill.hovered ? Apriell.Theme.retroHighlight : Apriell.Theme.retroBackground;
                        c.lineWidth = 0.8;
                        c.beginPath();
                        c.moveTo(9, 2);
                        c.lineTo(5.5, 7.5);
                        c.lineTo(8, 7.5);
                        c.lineTo(6.5, 12);
                        c.lineTo(11.5, 5.5);
                        c.lineTo(8.5, 5.5);
                        c.closePath();
                        c.fill();
                        c.stroke();
                    }
                }

                width: 18
                height: 14
                onPaint: paintBattery()

                Connections {
                    function onBatteryLevelChanged() {
                        batteryIcon.requestPaint();
                    }

                    function onChargingChanged() {
                        batteryIcon.requestPaint();
                    }

                    target: bar
                }

            }

            Text {
                text: bar.batteryLevel + "%"
                color: bar.lowBattery && !batteryPill.hovered ? Apriell.Theme.retroAlert : batteryPill.foreground
                font.family: Apriell.Theme.retroFontFamily
                font.pixelSize: Apriell.Theme.retroFontSize
            }

        }

        Pill {
            id: powerPill

            panel: bar.scope + "pwr"
            onClicked: {
            }

            Icon {
                name: "power"
                stroke: powerPill.foreground
            }

        }

    }

    HoverPopup {
        id: windowPopup

        target: windowPill
        name: "win"
        instance: bar.scope
        panelWidth: 236

        Column {
            width: parent.width
            visible: !bar.confirmKill

            Text {
                width: parent.width - 16
                x: 8
                text: bar.focused ? bar.focused.title : ""
                color: Apriell.Theme.retroText
                font.family: Apriell.Theme.retroFontFamily
                font.pixelSize: 12
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }

            Text {
                width: parent.width - 16
                x: 8
                text: "PID " + (bar.windowPid || "—") + " · workspace " + (bar.focused && bar.focused.workspace ? bar.focused.workspace.id : "—")
                color: Apriell.Theme.retroSecondary
                font.family: Apriell.Theme.retroFontFamily
                font.pixelSize: 10
            }

            Text {
                x: 8
                text: "MOVE TO WORKSPACE"
                color: Apriell.Theme.retroSecondary
                font.family: Apriell.Theme.retroFontFamily
                font.pixelSize: 10
            }

            Row {
                width: parent.width
                spacing: 4

                Rectangle {
                    width: 24
                    height: 28
                    color: previousWindowPage.hovered ? Apriell.Theme.retroHighlight : "transparent"
                    Behavior on color { ColorAnimation { duration: Apriell.Theme.retroRowDuration } }
                    opacity: bar.page === 0 ? 0.25 : 1

                    Icon {
                        anchors.centerIn: parent
                        name: "left"
                        stroke: previousWindowPage.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
                    }

                    HoverHandler { id: previousWindowPage }

                    TapHandler {
                        onTapped: {
                            if (bar.page > 0)
                                bar.page--;

                        }
                    }

                }

                Repeater {
                    model: 5

                    delegate: Rectangle {
                        required property int index
                        readonly property int destination: bar.page * 5 + index + 1
                        readonly property bool current: bar.focused && bar.focused.workspace && bar.focused.workspace.id === destination

                        width: 34
                        height: 28
                        color: current ? Apriell.Theme.retroHighlight : moveHover.hovered ? Apriell.Theme.retroHighlight : "transparent"
                        Behavior on color { ColorAnimation { duration: Apriell.Theme.retroRowDuration } }
                        opacity: current ? 0.5 : 1

                        Text {
                            anchors.centerIn: parent
                            text: parent.destination
                            color: parent.current || moveHover.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
                            font.family: Apriell.Theme.retroFontFamily
                            font.pixelSize: Apriell.Theme.retroFontSize
                        }

                        HoverHandler {
                            id: moveHover
                        }

                        TapHandler {
                            onTapped: {
                                if (!parent.current)
                                    bar.moveWindowTo(parent.destination);

                            }
                        }

                    }

                }

                Rectangle {
                    width: 24
                    height: 28
                    color: nextWindowPage.hovered ? Apriell.Theme.retroHighlight : "transparent"
                    Behavior on color { ColorAnimation { duration: Apriell.Theme.retroRowDuration } }
                    opacity: bar.page === 1 ? 0.25 : 1

                    Icon {
                        anchors.centerIn: parent
                        name: "right"
                        stroke: nextWindowPage.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
                    }

                    HoverHandler { id: nextWindowPage }

                    TapHandler {
                        onTapped: {
                            if (bar.page < 1)
                                bar.page++;

                        }
                    }

                }

            }

            Rectangle {
                width: parent.width - 12
                x: 6
                height: 1
                color: Apriell.Theme.retroDivider
            }

            Rectangle {
                width: parent.width
                height: 30
                color: term.hovered ? Apriell.Theme.retroHighlight : "transparent"
                Behavior on color { ColorAnimation { duration: Apriell.Theme.retroRowDuration } }

                Text {
                    x: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Terminate"
                    color: term.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 12
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: "SIGTERM"
                    color: term.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 10
                }

                HoverHandler {
                    id: term
                }

                TapHandler {
                    onTapped: {
                        bar.dispatchHyprland("killactive", "hl.dsp.window.close()");
                        Apriell.PanelController.closeNow();
                    }
                }

            }

            Rectangle {
                width: parent.width
                height: 30
                color: kill.hovered ? Apriell.Theme.retroHighlight : "transparent"
                Behavior on color { ColorAnimation { duration: Apriell.Theme.retroRowDuration } }

                Text {
                    x: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Force kill"
                    color: kill.hovered ? Apriell.Theme.retroBackground : Apriell.Theme.retroText
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 12
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    text: "SIGKILL"
                    color: kill.hovered ? Apriell.Theme.retroBackground : Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 10
                }

                HoverHandler {
                    id: kill
                }

                TapHandler {
                    onTapped: bar.confirmKill = true
                }

            }

        }

        Column {
            width: parent.width
            visible: bar.confirmKill

            Text {
                x: 8
                text: "Force kill " + (bar.focused && bar.focused.appId ? bar.focused.appId : "window") + "?"
                color: Apriell.Theme.retroText
                font.family: Apriell.Theme.retroFontFamily
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }

            Text {
                x: 8
                width: parent.width - 16
                text: "SIGKILL · PID " + (bar.windowPid || "—") + " · unsaved work is lost"
                color: Apriell.Theme.retroSecondary
                font.family: Apriell.Theme.retroFontFamily
                font.pixelSize: 10
                wrapMode: Text.Wrap
            }

            Row {
                width: parent.width

                Rectangle {
                    width: 118
                    height: 30
                    color: killCancelHover.hovered ? Apriell.Theme.retroHighlight : "transparent"
                    Behavior on color { ColorAnimation { duration: Apriell.Theme.retroRowDuration } }

                    Text {
                        anchors.centerIn: parent
                        text: "Cancel"
                        color: killCancelHover.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
                        font.family: Apriell.Theme.retroFontFamily
                        font.pixelSize: 12
                    }

                    HoverHandler {
                        id: killCancelHover
                    }

                    TapHandler {
                        onTapped: bar.confirmKill = false
                    }

                }

                Rectangle {
                    width: 118
                    height: 30
                    color: killNow.hovered ? Apriell.Theme.retroHighlight : "transparent"
                    Behavior on color { ColorAnimation { duration: Apriell.Theme.retroRowDuration } }

                    Text {
                        anchors.centerIn: parent
                        text: "Kill"
                        color: killNow.hovered ? Apriell.Theme.retroBackground : Apriell.Theme.retroText
                        font.family: Apriell.Theme.retroFontFamily
                        font.pixelSize: 12
                    }

                    HoverHandler {
                        id: killNow
                    }

                    TapHandler {
                        onTapped: bar.doKill()
                    }

                }

            }

        }

    }

    HoverPopup {
        target: btPill
        name: "bt"
        instance: bar.scope
        panelWidth: 268

        Column {
            width: parent.width

            Item {
                width: parent.width
                height: 36

                Icon {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    name: "bluetooth"
                }

                Text {
                    x: 34
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Bluetooth"
                    color: Apriell.Theme.retroText
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }

                Rectangle {
                    x: 210
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30
                    height: 16
                    color: bar.adapter && bar.adapter.enabled ? Apriell.Theme.retroHighlight : Apriell.Theme.retroBackground
                    border.width: 1
                    border.color: Apriell.Theme.retroHighlight

                    Rectangle {
                        width: 12
                        height: 12
                        x: bar.adapter && bar.adapter.enabled ? 16 : 2
                        y: 2
                        color: bar.adapter && bar.adapter.enabled ? Apriell.Theme.retroBackground : Apriell.Theme.retroText
                    }

                    TapHandler {
                        onTapped: {
                            if (bar.adapter)
                                bar.adapter.enabled = !bar.adapter.enabled;

                        }
                    }

                }

            }

            Text {
                visible: !bar.adapter || !bar.adapter.enabled
                x: 10
                width: 248
                text: "Turn on Bluetooth to see nearby devices"
                color: Apriell.Theme.retroSecondary
                font.family: Apriell.Theme.retroFontFamily
                font.pixelSize: 11
                wrapMode: Text.Wrap
            }

            Item {
                visible: bar.adapter && bar.adapter.enabled
                width: parent.width
                height: 26

                Text {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: bar.adapter && bar.adapter.discovering ? "Scanning…" : "NEARBY DEVICES"
                    color: Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 10
                    font.letterSpacing: 0.7
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: 26
                    height: 24
                    color: bluetoothRefreshHover.hovered ? Apriell.Theme.retroHighlight : "transparent"
                    Behavior on color { ColorAnimation { duration: Apriell.Theme.retroRowDuration } }

                    HoverHandler {
                        id: bluetoothRefreshHover
                    }

                    Icon {
                        anchors.centerIn: parent
                        name: "refresh"
                        stroke: bluetoothRefreshHover.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
                    }

                    TapHandler {
                        onTapped: {
                            if (bar.adapter) {
                                bar.adapter.discovering = true;
                                scanBtStop.restart();
                            }
                        }
                    }

                }

            }

            Repeater {
                model: bar.adapter && bar.adapter.enabled ? bar.adapter.devices : null

                delegate: Rectangle {
                    required property var modelData

                    width: parent.width
                    height: 30
                    color: bluetoothDeviceHover.hovered ? Apriell.Theme.retroHighlight : "transparent"
                    Behavior on color { ColorAnimation { duration: Apriell.Theme.retroRowDuration } }

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 8
                        spacing: 6

                        Text {
                            width: 14
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.connected ? "✓" : ""
                            color: bluetoothDeviceHover.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
                            font.family: Apriell.Theme.retroFontFamily
                            font.pixelSize: 12
                        }

                        Text {
                            width: 120
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.name || modelData.deviceName
                            color: bluetoothDeviceHover.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
                            font.family: Apriell.Theme.retroFontFamily
                            font.pixelSize: 12
                            font.weight: modelData.connected ? Font.Bold : Font.Normal
                            elide: Text.ElideRight
                        }

                        Text {
                            width: 98
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.state === BluetoothDeviceState.Connecting ? "Connecting…" : modelData.state === BluetoothDeviceState.Disconnecting ? "Disconnecting…" : modelData.connected ? "Connected" + (modelData.batteryAvailable ? " · " + Math.round(modelData.battery * 100) + "%" : "") : "Device"
                            color: bluetoothDeviceHover.hovered ? Apriell.Theme.retroInverse : modelData.connected ? Apriell.Theme.retroText : Apriell.Theme.retroSecondary
                            font.family: Apriell.Theme.retroFontFamily
                            font.pixelSize: 10
                            horizontalAlignment: Text.AlignRight
                            elide: Text.ElideRight
                        }

                    }

                    HoverHandler {
                        id: bluetoothDeviceHover
                    }

                    TapHandler {
                        onTapped: {
                            if (modelData.state !== BluetoothDeviceState.Connecting && modelData.state !== BluetoothDeviceState.Disconnecting && !modelData.pairing)
                                modelData.connected ? modelData.disconnect() : modelData.paired ? modelData.connect() : modelData.pair();

                        }
                    }

                }

            }

            Text {
                width: parent.width
                text: bar.adapter && bar.adapter.devices.values.some((d) => {
                    return d.connected;
                }) ? bar.adapter.devices.values.filter((d) => {
                    return d.connected;
                }).length + " device connected" : "No device connected"
                color: Apriell.Theme.retroSecondary
                font.family: Apriell.Theme.retroFontFamily
                font.pixelSize: 10
                x: 10
            }

        }

    }

    HoverPopup {
        id: wifiPopup

        target: wifiPill
        name: "net"
        instance: bar.scope
        panelWidth: 268

        Column {
            width: parent.width

            Item {
                width: parent.width
                height: 36

                Icon {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    name: "wifi"
                }

                Text {
                    x: 32
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Wi-Fi"
                    color: Apriell.Theme.retroText
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }

                Rectangle {
                    x: 230
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30
                    height: 16
                    color: Networking.wifiEnabled ? Apriell.Theme.retroHighlight : Apriell.Theme.retroBackground
                    border.width: 1
                    border.color: Apriell.Theme.retroHighlight

                    Rectangle {
                        width: 12
                        height: 12
                        x: Networking.wifiEnabled ? 16 : 2
                        y: 2
                        color: Networking.wifiEnabled ? Apriell.Theme.retroBackground : Apriell.Theme.retroText
                    }

                    TapHandler {
                        onTapped: Networking.wifiEnabled = !Networking.wifiEnabled
                    }

                }

            }

            Text {
                visible: !Networking.wifiEnabled
                x: 10
                width: 248
                text: "Turn on Wi-Fi to see available networks"
                color: Apriell.Theme.retroSecondary
                font.family: Apriell.Theme.retroFontFamily
                font.pixelSize: 11
                wrapMode: Text.Wrap
            }

            Item {
                visible: Networking.wifiEnabled
                width: parent.width
                height: 26

                Text {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: bar.wifiDevice && bar.wifiDevice.scannerEnabled ? "Scanning…" : "AVAILABLE NETWORKS"
                    color: Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 10
                    font.letterSpacing: 0.7
                }

                Rectangle {
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: 26
                    height: 24
                    color: wifiRefreshHover.hovered ? Apriell.Theme.retroHighlight : "transparent"
                    Behavior on color { ColorAnimation { duration: Apriell.Theme.retroRowDuration } }

                    HoverHandler {
                        id: wifiRefreshHover
                    }

                    Icon {
                        anchors.centerIn: parent
                        name: "refresh"
                        stroke: wifiRefreshHover.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
                    }

                    TapHandler {
                        onTapped: {
                            if (bar.wifiDevice) {
                                bar.wifiDevice.scannerEnabled = true;
                                scanWifiStop.restart();
                            }
                        }
                    }

                }

            }

            Repeater {
                model: Networking.wifiEnabled && bar.wifiDevice ? bar.wifiDevice.networks : null

                delegate: Rectangle {
                    required property var modelData

                    width: parent.width
                    height: 30
                    color: wifiNetworkHover.hovered ? Apriell.Theme.retroHighlight : "transparent"
                    Behavior on color { ColorAnimation { duration: Apriell.Theme.retroRowDuration } }

                    Item {
                        x: 10
                        width: 14
                        height: 14
                        anchors.verticalCenter: parent.verticalCenter

                        Icon {
                            visible: modelData.security !== WifiSecurityType.Open
                            anchors.centerIn: parent
                            name: "lock"
                            stroke: wifiNetworkHover.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
                        }

                        Icon {
                            visible: modelData.connected
                            anchors.centerIn: parent
                            name: "check"
                            stroke: wifiNetworkHover.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
                        }

                    }

                    Text {
                        x: 30
                        width: 174
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.name
                        color: wifiNetworkHover.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
                        font.family: Apriell.Theme.retroFontFamily
                        font.pixelSize: 12
                        font.weight: modelData.connected ? Font.Bold : Font.Normal
                        elide: Text.ElideRight
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.stateChanging ? "Connecting…" : Math.round(modelData.signalStrength * 100) + "%"
                        color: wifiNetworkHover.hovered ? Apriell.Theme.retroInverse : modelData.connected ? Apriell.Theme.retroText : Apriell.Theme.retroSecondary
                        font.family: Apriell.Theme.retroFontFamily
                        font.pixelSize: 10
                    }

                    HoverHandler {
                        id: wifiNetworkHover
                    }

                    TapHandler {
                        onTapped: {
                            if (!modelData.stateChanging)
                                modelData.connected ? modelData.disconnect() : modelData.connect();

                        }
                    }

                    Connections {
                        function onConnectionFailed(reason) {
                            bar.pendingWifi = modelData;
                            bar.wifiPassword = "";
                        }

                        target: modelData
                    }

                }

            }

            Item {
                width: parent.width
                height: 26

                Rectangle {
                    x: 10
                    width: parent.width - 20
                    height: 1
                    color: Apriell.Theme.retroDivider
                }

                Text {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Ethernet"
                    color: Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 10
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: !bar.ethernetDevice ? "Unavailable" : bar.ethernetConnected ? "Connected" : "Disconnected"
                    color: bar.ethernetConnected ? Apriell.Theme.retroText : Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 10
                }

            }

            Row {
                visible: !!bar.pendingWifi
                width: parent.width
                spacing: 4

                TextInput {
                    id: wifiPasswordInput

                    x: 8
                    width: 196
                    height: 28
                    echoMode: TextInput.Password
                    text: bar.wifiPassword
                    onTextChanged: bar.wifiPassword = text
                    color: Apriell.Theme.retroText
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 11
                    leftPadding: 6

                    Rectangle {
                        anchors.fill: parent
                        z: -1
                        color: wifiPasswordInput.activeFocus ? Apriell.Theme.retroInputFocus : Apriell.Theme.retroBackground
                        border.width: 1
                        border.color: Apriell.Theme.retroHighlight
                    }

                    TapHandler {
                        onTapped: wifiPopup.focusInput(wifiPasswordInput)
                    }

                }

                Rectangle {
                    width: 54
                    height: 28
                    color: connectPassword.hovered ? Apriell.Theme.retroHighlight : "transparent"
                    Behavior on color { ColorAnimation { duration: Apriell.Theme.retroRowDuration } }

                    Text {
                        anchors.centerIn: parent
                        text: "Connect"
                        color: connectPassword.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
                        font.family: Apriell.Theme.retroFontFamily
                        font.pixelSize: 10
                    }

                    HoverHandler {
                        id: connectPassword
                    }

                    TapHandler {
                        onTapped: {
                            if (bar.pendingWifi && bar.wifiPassword.length) {
                                bar.pendingWifi.connectWithPsk(bar.wifiPassword);
                                bar.wifiPassword = "";
                            }
                        }
                    }

                }

                Rectangle {
                    width: 20
                    height: 28
                    color: cancelPasswordHover.hovered ? Apriell.Theme.retroHighlight : "transparent"
                    Behavior on color { ColorAnimation { duration: Apriell.Theme.retroRowDuration } }

                    Text {
                        anchors.centerIn: parent
                        text: "×"
                        color: cancelPasswordHover.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroSecondary
                        font.family: Apriell.Theme.retroFontFamily
                        font.pixelSize: 14
                    }

                    HoverHandler { id: cancelPasswordHover }

                    TapHandler {
                        onTapped: {
                            bar.pendingWifi = null;
                            bar.wifiPassword = "";
                        }
                    }

                }

            }

            Connections {
                function onConnectedChanged() {
                    if (bar.pendingWifi && bar.pendingWifi.connected)
                        bar.pendingWifi = null;

                }

                target: bar.pendingWifi
            }

            Text {
                width: parent.width - 16
                x: 8
                text: bar.activeNetwork ? bar.activeNetwork.name + (bar.publicIp ? " · Public IP " + bar.publicIp : "") : bar.ethernetConnected ? "Ethernet · Connected" : "No internet connection"
                color: Apriell.Theme.retroSecondary
                font.family: Apriell.Theme.retroFontFamily
                font.pixelSize: 10
                elide: Text.ElideRight
            }

        }

    }

    HoverPopup {
        target: batteryPill
        name: "bat"
        instance: bar.scope
        panelWidth: 268

        Column {
            width: parent.width

            Item {
                width: parent.width
                height: 36

                Icon {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    name: "battery"
                }

                Text {
                    x: 32
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Battery"
                    color: Apriell.Theme.retroText
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                }

                Text {
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: !bar.battery || !bar.battery.ready ? "" : bar.battery.state === UPowerDeviceState.FullyCharged ? "Fully charged" : bar.charging ? "Charging" : "On battery"
                    color: Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 10
                }

            }

            Item {
                width: parent.width
                height: 60

                Text {
                    x: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: bar.batteryHealthPercentage > 0 ? Math.round(bar.batteryHealthPercentage) + "%" : "n/a"
                    color: Apriell.Theme.retroText
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 28
                    font.weight: Font.Bold
                }

                Column {
                    x: 102
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 3

                    Text {
                        text: "Battery health"
                        color: Apriell.Theme.retroSecondary
                        font.family: Apriell.Theme.retroFontFamily
                        font.pixelSize: 11
                    }

                    Text {
                        text: bar.batteryHealthPercentage <= 0 ? "Not reported" : bar.batteryHealthPercentage >= 80 ? "Good" : bar.batteryHealthPercentage >= 60 ? "Fair" : "Replace soon"
                        color: Apriell.Theme.retroText
                        font.family: Apriell.Theme.retroFontFamily
                        font.pixelSize: 12
                    }

                }

            }

            Rectangle {
                x: 10
                width: 248
                height: 4
                color: Apriell.Theme.retroDivider

                Rectangle {
                    width: parent.width * bar.batteryHealthPercentage / 100
                    height: parent.height
                    color: Apriell.Theme.retroHighlight
                }

            }

            Item {
                width: 1
                height: 8
            }

            Repeater {
                model: bar.batteryRows

                delegate: Item {
                    required property var modelData

                    width: parent.width
                    height: 26

                    Text {
                        x: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData[0]
                        color: Apriell.Theme.retroSecondary
                        font.family: Apriell.Theme.retroFontFamily
                        font.pixelSize: 11
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData[1]
                        color: Apriell.Theme.retroText
                        font.family: Apriell.Theme.retroFontFamily
                        font.pixelSize: 11
                    }

                }

            }

        }

    }

    HoverPopup {
        target: powerPill
        name: "pwr"
        instance: bar.scope
        panelWidth: 210
        onShownChanged: {
            if (!shown)
                bar.powerAction = "";

        }

        Column {
            width: parent.width
            visible: bar.powerAction === ""

            Repeater {
                model: [["Restart", "restart", "refresh"], ["Log out", "logout", "logout"], ["Shut down", "shutdown", "power"]]

                delegate: Rectangle {
                    required property var modelData

                    x: 4
                    width: parent.width - 8
                    height: 32
                    color: powerItemHover.hovered ? Apriell.Theme.retroHighlight : "transparent"
                    Behavior on color { ColorAnimation { duration: Apriell.Theme.retroRowDuration } }

                    Icon {
                        x: 6
                        anchors.verticalCenter: parent.verticalCenter
                        name: modelData[2]
                        stroke: powerItemHover.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
                    }

                    Text {
                        x: 30
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData[0]
                        color: powerItemHover.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
                        font.family: Apriell.Theme.retroFontFamily
                        font.pixelSize: 12
                    }

                    HoverHandler {
                        id: powerItemHover
                    }

                    TapHandler {
                        onTapped: bar.powerAction = modelData[1]
                    }

                }

            }

        }

        Column {
            width: parent.width
            visible: bar.powerAction !== ""

            Text {
                x: 10
                text: bar.powerAction === "restart" ? "Restart?" : bar.powerAction === "logout" ? "Log out?" : "Shut down?"
                color: Apriell.Theme.retroText
                font.family: Apriell.Theme.retroFontFamily
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }

            Text {
                x: 10
                text: "Unsaved work will be lost."
                color: Apriell.Theme.retroSecondary
                font.family: Apriell.Theme.retroFontFamily
                font.pixelSize: 10
            }

            Row {
                width: parent.width

                Rectangle {
                    width: 105
                    height: 30
                    color: powerCancelHover.hovered ? Apriell.Theme.retroHighlight : "transparent"
                    Behavior on color { ColorAnimation { duration: Apriell.Theme.retroRowDuration } }

                    Text {
                        anchors.centerIn: parent
                        text: "Cancel"
                        color: powerCancelHover.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
                        font.family: Apriell.Theme.retroFontFamily
                        font.pixelSize: 12
                    }

                    HoverHandler {
                        id: powerCancelHover
                    }

                    TapHandler {
                        onTapped: bar.powerAction = ""
                    }

                }

                Rectangle {
                    width: 105
                    height: 30
                    color: confirm.hovered ? Apriell.Theme.retroHighlight : "transparent"
                    Behavior on color { ColorAnimation { duration: Apriell.Theme.retroRowDuration } }

                    Text {
                        anchors.centerIn: parent
                        text: "Confirm"
                        color: confirm.hovered ? Apriell.Theme.retroBackground : Apriell.Theme.retroText
                        font.family: Apriell.Theme.retroFontFamily
                        font.pixelSize: 12
                    }

                    HoverHandler {
                        id: confirm
                    }

                    TapHandler {
                        onTapped: bar.doPower()
                    }

                }

            }

        }

    }

    HoverPopup {
        id: calendarPopup

        target: clockPill
        name: "cal"
        instance: bar.scope
        panelWidth: 340
        centeredOnTarget: true

        Flickable {
            width: parent.width
            height: Math.min(560, bar.screen ? bar.screen.height - 48 : 520)
            clip: true
            contentHeight: calendarContent.implicitHeight

            Column {
                id: calendarContent

                width: parent.width

                Item {
                    width: parent.width
                    height: 34

                    Text {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        text: new Date(bar.year, bar.month, 1).toLocaleDateString(Qt.locale("en_GB"), "MMMM yyyy")
                        color: Apriell.Theme.retroText
                        font.family: Apriell.Theme.retroFontFamily
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }

                    Rectangle {
                        x: 208
                        width: 48
                        height: 24
                        color: today.hovered ? Apriell.Theme.retroHighlight : "transparent"
                        Behavior on color { ColorAnimation { duration: Apriell.Theme.retroRowDuration } }

                        Text {
                            anchors.centerIn: parent
                            text: "Today"
                            color: today.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
                            font.family: Apriell.Theme.retroFontFamily
                            font.pixelSize: 10
                        }

                        HoverHandler {
                            id: today
                        }

                        TapHandler {
                            onTapped: {
                                const d = new Date();
                                bar.year = d.getFullYear();
                                bar.month = d.getMonth();
                                bar.selectedDay = bar.dateKey(d);
                            }
                        }

                    }

                    Rectangle {
                        x: 262
                        width: 24
                        height: 24
                        color: previousMonth.hovered ? Apriell.Theme.retroHighlight : "transparent"
                        Behavior on color { ColorAnimation { duration: Apriell.Theme.retroRowDuration } }

                        Icon {
                            anchors.centerIn: parent
                            name: "left"
                            stroke: previousMonth.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
                        }

                        HoverHandler {
                            id: previousMonth
                        }

                        TapHandler {
                            onTapped: {
                                bar.month--;
                                if (bar.month < 0) {
                                    bar.month = 11;
                                    bar.year--;
                                }
                            }
                        }

                    }

                    Rectangle {
                        x: 290
                        width: 24
                        height: 24
                        color: nextMonth.hovered ? Apriell.Theme.retroHighlight : "transparent"
                        Behavior on color { ColorAnimation { duration: Apriell.Theme.retroRowDuration } }

                        Icon {
                            anchors.centerIn: parent
                            name: "right"
                            stroke: nextMonth.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
                        }

                        HoverHandler {
                            id: nextMonth
                        }

                        TapHandler {
                            onTapped: {
                                bar.month++;
                                if (bar.month > 11) {
                                    bar.month = 0;
                                    bar.year++;
                                }
                            }
                        }

                    }

                }

                Item {
                    width: parent.width
                    height: 26

                    Rectangle {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        width: 6
                        height: 6
                        color: Apriell.Theme.retroHighlight

                        SequentialAnimation on opacity {
                            loops: Animation.Infinite

                            NumberAnimation {
                                to: 0.25
                                duration: 1000
                            }

                            NumberAnimation {
                                to: 1
                                duration: 1000
                            }

                        }

                    }

                    Text {
                        x: 24
                        width: 254
                        anchors.verticalCenter: parent.verticalCenter
                        text: Apriell.CalendarData.syncing ? "Google Calendar · syncing…" : "Google Calendar · synced " + Math.max(0, Math.floor((clock.date - bar.lastSync) / 1000)) + "s ago"
                        color: Apriell.Theme.retroSecondary
                        font.family: Apriell.Theme.retroFontFamily
                        font.pixelSize: 10
                        elide: Text.ElideRight
                    }

                    Rectangle {
                        x: 286
                        width: 42
                        height: 24
                        color: syncCalendar.hovered ? Apriell.Theme.retroHighlight : "transparent"
                        Behavior on color { ColorAnimation { duration: Apriell.Theme.retroRowDuration } }

                        Text {
                            anchors.centerIn: parent
                            text: "Sync"
                            color: syncCalendar.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
                            font.family: Apriell.Theme.retroFontFamily
                            font.pixelSize: 10
                        }

                        HoverHandler {
                            id: syncCalendar
                        }

                        TapHandler {
                            onTapped: {
                                Apriell.CalendarData.sync();
                            }
                        }

                    }

                }

                GridLayout {
                    width: 322
                    x: 8
                    columns: 7
                    columnSpacing: 2
                    rowSpacing: 2

                    Repeater {
                        model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

                        delegate: Text {
                            required property string modelData

                            text: modelData
                            color: modelData === "Su" ? Apriell.Theme.retroAlert : Apriell.Theme.retroSecondary
                            font.family: Apriell.Theme.retroFontFamily
                            font.pixelSize: 10
                            horizontalAlignment: Text.AlignHCenter
                            Layout.fillWidth: true
                            Layout.preferredHeight: 20
                        }

                    }

                    Repeater {
                        model: ((new Date(bar.year, bar.month, 1).getDay() + 6) % 7) + new Date(bar.year, bar.month + 1, 0).getDate()

                        delegate: Rectangle {
                            required property int index
                            readonly property int day: index - ((new Date(bar.year, bar.month, 1).getDay() + 6) % 7) + 1
                            readonly property string key: day > 0 && day <= new Date(bar.year, bar.month + 1, 0).getDate() ? bar.dateKey(new Date(bar.year, bar.month, day)) : ""
                            readonly property bool isToday: key === bar.dateKey(new Date())
                            readonly property bool hasEvent: key !== "" && (bar.dayEvents(key).length > 0 || !!bar.holidays[key])

                            Layout.fillWidth: true
                            Layout.preferredHeight: 30
                            color: isToday ? Apriell.Theme.retroHighlight : calendarDayHover.hovered ? Apriell.Theme.retroHighlight : "transparent"
                            Behavior on color { ColorAnimation { duration: Apriell.Theme.retroRowDuration } }
                            border.width: key === bar.selectedDay && !isToday ? 1 : 0
                            border.color: Apriell.Theme.retroHighlight

                            Text {
                                anchors.centerIn: parent
                                text: parent.key ? parent.day : ""
                                color: parent.isToday || calendarDayHover.hovered ? Apriell.Theme.retroInverse : (index % 7 === 6 || !!bar.holidays[parent.key] ? Apriell.Theme.retroAlert : Apriell.Theme.retroText)
                                font.family: Apriell.Theme.retroFontFamily
                                font.pixelSize: 12
                                font.weight: parent.isToday ? Font.Bold : Font.Normal
                            }

                            Rectangle {
                                visible: parent.hasEvent
                                width: 3
                                height: 3
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 3
                                color: parent.isToday || calendarDayHover.hovered ? Apriell.Theme.retroInverse : Apriell.Theme.retroText
                            }

                            HoverHandler {
                                id: calendarDayHover
                            }

                            TapHandler {
                                onTapped: {
                                    if (parent.key)
                                        bar.selectedDay = parent.key;

                                }
                            }

                        }

                    }

                }

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Apriell.Theme.retroDivider
                }

                Text {
                    x: 10
                    height: 24
                    text: new Date(bar.selectedDay + "T00:00:00").toLocaleDateString(Qt.locale("en_GB"), "dddd d MMMM").toUpperCase()
                    color: Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 10
                    font.letterSpacing: 0.5
                }

                Repeater {
                    model: bar.selectedItems()

                    delegate: Topbar.EventRow {
                        required property var modelData

                        event: modelData
                        onRemoveRequested: bar.removeEvent(modelData.id)
                    }

                }

                Text {
                    visible: bar.selectedItems().length === 0
                    x: 10
                    text: "Nothing scheduled"
                    color: Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 11
                }

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Apriell.Theme.retroDivider
                }

                Text {
                    x: 10
                    height: 24
                    text: "UPCOMING"
                    color: Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 10
                    font.letterSpacing: 0.5
                }

                Repeater {
                    model: bar.allDayEvents()

                    delegate: Topbar.EventRow {
                        required property var modelData

                        event: modelData
                        upcoming: true
                        onRemoveRequested: bar.removeEvent(modelData.id)
                    }

                }

                Text {
                    visible: bar.allDayEvents().length === 0
                    x: 10
                    text: "Nothing coming up"
                    color: Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 11
                }

                Rectangle {
                    width: parent.width
                    height: 1
                    color: Apriell.Theme.retroDivider
                }

                Text {
                    x: 10
                    height: 24
                    text: "ADD EVENT (MANUAL)"
                    color: Apriell.Theme.retroSecondary
                    font.family: Apriell.Theme.retroFontFamily
                    font.pixelSize: 10
                    font.letterSpacing: 0.5
                }

                Column {
                    x: 10
                    width: 318
                    spacing: 4

                    TextInput {
                        id: eventTitle

                        property string placeholder: "Event title"

                        width: parent.width
                        height: 28
                        color: Apriell.Theme.retroText
                        font.family: Apriell.Theme.retroFontFamily
                        font.pixelSize: 12
                        verticalAlignment: TextInput.AlignTop
                        topPadding: 6
                        leftPadding: 8

                        Rectangle {
                            anchors.fill: parent
                            z: -1
                            color: eventTitle.activeFocus ? Apriell.Theme.retroInputFocus : Apriell.Theme.retroBackground
                            border.width: 1
                            border.color: Apriell.Theme.retroHighlight
                        }

                        Text {
                            visible: eventTitle.text.length === 0
                            x: 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: eventTitle.placeholder
                            color: Apriell.Theme.retroSecondary
                            font: eventTitle.font
                        }

                        TapHandler {
                            onTapped: calendarPopup.focusInput(eventTitle)
                        }

                    }

                    Row {
                        width: parent.width
                        height: 28
                        spacing: 4

                        TextInput {
                            id: eventDate

                            width: 184
                            height: 28
                            text: bar.selectedDay
                            color: Apriell.Theme.retroText
                            font.family: Apriell.Theme.retroFontFamily
                            font.pixelSize: 11
                            verticalAlignment: TextInput.AlignTop
                            topPadding: 6
                            leftPadding: 6

                            Rectangle {
                                anchors.fill: parent
                                z: -1
                                color: eventDate.activeFocus ? Apriell.Theme.retroInputFocus : Apriell.Theme.retroBackground
                                border.width: 1
                                border.color: Apriell.Theme.retroHighlight
                            }

                            TapHandler {
                                onTapped: calendarPopup.focusInput(eventDate)
                            }

                        }

                        TextInput {
                            id: eventTime

                            width: 130
                            height: 28
                            text: "09:00"
                            color: Apriell.Theme.retroText
                            font.family: Apriell.Theme.retroFontFamily
                            font.pixelSize: 11
                            verticalAlignment: TextInput.AlignTop
                            topPadding: 6
                            leftPadding: 6

                            Rectangle {
                                anchors.fill: parent
                                z: -1
                                color: eventTime.activeFocus ? Apriell.Theme.retroInputFocus : Apriell.Theme.retroBackground
                                border.width: 1
                                border.color: Apriell.Theme.retroHighlight
                            }

                            TapHandler {
                                onTapped: calendarPopup.focusInput(eventTime)
                            }

                        }

                    }

                    Rectangle {
                        width: parent.width
                        height: 28
                        color: Apriell.Theme.retroHighlight

                        Text {
                            anchors.centerIn: parent
                            text: "Add event"
                            color: Apriell.Theme.retroBackground
                            font.family: Apriell.Theme.retroFontFamily
                            font.pixelSize: 12
                            font.weight: Font.Bold
                        }

                        HoverHandler {
                            id: add
                        }

                        TapHandler {
                            onTapped: {
                                bar.addEvent(eventTitle.text, eventDate.text, eventTime.text);
                                eventTitle.text = "";
                            }
                        }

                    }

                }

                Item {
                    width: 1
                    height: 6
                }

            }

        }

    }

    Connections {
        function onCurrentChanged() {
            if (Apriell.PanelController.current !== bar.scope + "win")
                bar.confirmKill = false;

            if (Apriell.PanelController.current !== bar.scope + "pwr")
                bar.powerAction = "";

            if (Apriell.PanelController.current !== bar.scope + "bt" && bar.adapter) {
                bar.adapter.discovering = false;
                scanBtStop.stop();
            }
            if (Apriell.PanelController.current !== bar.scope + "net" && bar.wifiDevice) {
                bar.wifiDevice.scannerEnabled = false;
                scanWifiStop.stop();
            }
        }

        target: Apriell.PanelController
    }

    Shortcut {
        sequence: "Escape"
        context: Qt.ApplicationShortcut
        onActivated: Apriell.PanelController.closeNow()
    }

}
