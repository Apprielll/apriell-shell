import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import ".." as Apriell
pragma Singleton

Singleton {
    id: root

    property var history: []
    property var toasts: []
    property bool dnd: false
    property bool drawerOpen: false
    property string panelInstance: ""
    readonly property int unreadCount: history.filter((item) => !item.read).length

    function urgency(notification) {
        return notification.urgency === NotificationUrgency.Critical ? 2
            : notification.urgency === NotificationUrgency.Low ? 0 : 1;
    }

    function monogram(notification) {
        const source = notification.appName || notification.desktopEntry || "?";
        const words = source.trim().split(/[^A-Za-z0-9]+/).filter((word) => word.length > 0);
        if (words.length > 1)
            return (words[0][0] + words[1][0]).toUpperCase();
        return source.replace(/[^A-Za-z0-9]/g, "").slice(0, 2).toUpperCase() || "?";
    }

    function snapshot(notification) {
        const hint = notification.hints || {};
        return {
            id: notification.id,
            notification: notification,
            app: notification.appName || notification.desktopEntry || "Application",
            ic: monogram(notification),
            title: notification.summary,
            body: notification.body,
            urgency: urgency(notification),
            actions: notification.actions,
            progress: typeof hint.value === "number" ? Math.max(0, Math.min(100, hint.value)) : -1,
            time: new Date(),
            timeout: notification.expireTimeout >= 0 ? notification.expireTimeout * 1000 : (urgency(notification) === 2 ? 0 : urgency(notification) === 0 ? 5000 : 6000),
            remaining: notification.expireTimeout >= 0 ? notification.expireTimeout * 1000 : (urgency(notification) === 2 ? 0 : urgency(notification) === 0 ? 5000 : 6000),
            hovered: false,
            closing: false,
            transient: notification.transient
        };
    }

    function receive(notification) {
        notification.tracked = true;
        const existing = toasts.findIndex((item) => item.id === notification.id);
        const item = snapshot(notification);
        if (existing >= 0) {
            const updated = toasts.slice();
            item.time = updated[existing].time;
            item.remaining = item.timeout;
            updated[existing] = item;
            toasts = updated;
            return;
        }

        if (!item.transient) {
            const nextHistory = history.slice();
            nextHistory.unshift({
                id: item.id,
                app: item.app,
                ic: item.ic,
                title: item.title,
                body: item.body,
                urgency: item.urgency,
                time: item.time,
                read: drawerOpen
            });
            history = nextHistory.slice(0, 30);
        }

        if (dnd && item.urgency < 2)
            return;

        const next = toasts.concat([item]);
        if (next.length > 4) {
            const evict = next.findIndex((candidate, index) => index < next.length - 1 && candidate.urgency < 2);
            if (evict >= 0)
                closeToast(next[evict], "dismiss");
        }
        toasts = next;
    }

    function closeToast(item, closeReason) {
        if (!item || item.closing)
            return;
        item.closing = true;
        const next = toasts.slice();
        const index = next.findIndex((candidate) => candidate.id === item.id);
        if (index >= 0) {
            next[index] = item;
            toasts = next;
        }
        Qt.callLater(() => {
            if (item.notification && item.notification.tracked) {
                if (closeReason === "expire")
                    item.notification.expire();
                else if (closeReason === "dismiss")
                    item.notification.dismiss();
            }
        });
    }

    function finishToast(item) {
        toasts = toasts.filter((candidate) => candidate.id !== item.id);
    }

    function handleClosed(notification) {
        const item = toasts.find((candidate) => candidate.notification === notification);
        if (item)
            closeToast(item, "none");
    }

    function dismiss(item) {
        closeToast(item, "dismiss");
    }

    function runAction(item, index) {
        if (!item || !item.notification || index < 0 || index >= item.actions.length)
            return;
        item.actions[index].invoke();
        closeToast(item, "dismiss");
    }

    function clearHistory() {
        history = [];
    }

    function removeHistory(id) {
        history = history.filter((item) => item.id !== id);
    }

    function openDrawer(instance) {
        panelInstance = instance;
        history = history.map((item) => ({
            id: item.id,
            app: item.app,
            ic: item.ic,
            title: item.title,
            body: item.body,
            urgency: item.urgency,
            time: item.time,
            read: true
        }));
        drawerOpen = true;
        Apriell.PanelController.open(instance + "notif");
    }

    function closeDrawer() {
        drawerOpen = false;
        if (Apriell.PanelController.current === panelInstance + "notif")
            Apriell.PanelController.closeNow();
    }

    NotificationServer {
        id: server
        actionsSupported: true
        keepOnReload: false
        bodySupported: true
        bodyMarkupSupported: false
        persistenceSupported: true
        onNotification: (notification) => root.receive(notification)
    }

    Instantiator {
        model: server.trackedNotifications

        delegate: Connections {
            required property var modelData
            target: modelData
            function onClosed() {
                root.handleClosed(modelData);
            }
        }
    }

    Timer {
        interval: 100
        repeat: true
        running: true
        onTriggered: {
            let changed = false;
            const next = root.toasts.slice();
            next.forEach((item) => {
                if (item.timeout <= 0 || item.hovered || item.closing)
                    return;
                item.remaining -= 100;
                changed = true;
                if (item.remaining <= 0)
                    root.closeToast(item, "expire");
            });
            if (changed)
                root.toasts = next;
        }
    }

    Connections {
        target: Apriell.PanelController
        function onCurrentChanged() {
            if (root.drawerOpen && Apriell.PanelController.current !== root.panelInstance + "notif")
                root.drawerOpen = false;
        }
    }
}
