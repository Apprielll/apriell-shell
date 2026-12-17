import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland
import ".." as Apriell
pragma Singleton

Singleton {
    id: root

    property string password: ""
    property string feedback: "Enter your password"
    property int failures: 0
    readonly property bool busy: auth.active
    readonly property bool locked: sessionLock.locked

    function start() {
        if (sessionLock.locked)
            return;
        password = "";
        feedback = "Enter your password";
        failures = 0;
        sessionLock.locked = true;
    }

    function submit(value) {
        if (!sessionLock.secure || auth.active || !value)
            return;
        password = value;
        feedback = "Checking…";
        if (!auth.start()) {
            password = "";
            feedback = "Authentication unavailable";
        }
    }

    WlSessionLock {
        id: sessionLock

        Apriell.LockSurface {
            lock: sessionLock
        }
    }

    PamContext {
        id: auth
        config: "lock"
        configDirectory: Quickshell.shellDir + "/assets/pam.d"

        onResponseRequiredChanged: {
            if (!responseRequired)
                return;
            const answer = root.password;
            root.password = "";
            respond(answer);
        }

        onCompleted: result => {
            root.password = "";
            if (result === PamResult.Success) {
                root.feedback = "";
                sessionLock.locked = false;
            } else if (result === PamResult.Failed || result === PamResult.MaxTries) {
                root.failures++;
                root.feedback = "Incorrect password · attempt " + root.failures;
            } else {
                root.feedback = "Authentication unavailable";
            }
        }
    }

    IpcHandler {
        target: "lock"
        function lock(): void { root.start(); }
        function state(): string { return root.locked ? "locked" : "unlocked"; }
        function secure(): bool { return sessionLock.secure; }
    }
}
