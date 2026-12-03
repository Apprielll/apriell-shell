import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
pragma Singleton

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.ready ? Pipewire.defaultAudioSink : null
    readonly property bool available: sink?.ready ?? false
    readonly property real volume: available ? sink.audio.volume : 0
    readonly property bool muted: available ? sink.audio.muted : false

    signal changed()

    onVolumeChanged: root.changed()
    onMutedChanged: root.changed()

    function setVolume(percent) {
        if (!available || !sink.audio)
            return;
        if (percent > 0)
            sink.audio.muted = false;
        sink.audio.volume = Math.max(0, Math.min(1, percent / 100));
    }

    function toggleMute() {
        if (available && sink.audio)
            sink.audio.muted = !sink.audio.muted;
    }

    PwObjectTracker {
        objects: root.sink ? [root.sink] : []
    }

}
