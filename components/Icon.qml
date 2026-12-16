import QtQuick
import ".." as Apriell

Canvas {
    id: root

    property string name: "clock"
    property color stroke: Apriell.Theme.retroText

    width: 14
    height: 14
    onPaint: {
        const c = getContext("2d");
        c.reset();
        c.strokeStyle = root.stroke;
        c.lineWidth = 2;
        c.lineCap = "round";
        c.lineJoin = "round";
        const line = (x1, y1, x2, y2) => {
            c.beginPath();
            c.moveTo(x1, y1);
            c.lineTo(x2, y2);
            c.stroke();
        };
        const circle = (x, y, r) => {
            c.beginPath();
            c.arc(x, y, r, 0, Math.PI * 2);
            c.stroke();
        };
        if (name === "grid") {
            c.strokeRect(1, 1, 5, 5);
            c.strokeRect(8, 1, 5, 5);
            c.strokeRect(1, 8, 5, 5);
            c.strokeRect(8, 8, 5, 5);
        } else if (name === "bell") {
            c.beginPath();
            c.arc(7, 5.5, 4.2, Math.PI, 0);
            c.lineTo(11.2, 9.5);
            c.lineTo(13, 11);
            c.lineTo(1, 11);
            c.lineTo(2.8, 9.5);
            c.closePath();
            c.stroke();
            c.beginPath();
            c.arc(7, 12, 1.4, 0, Math.PI);
            c.stroke();
        } else if (name === "bluetooth") {
            line(7, 0.8, 7, 13.2);
            line(7, 0.8, 11, 4.5);
            line(11, 4.5, 3, 10.7);
            line(7, 13.2, 11, 9.5);
            line(11, 9.5, 3, 3.3);
        } else if (name === "wifi") {
            c.beginPath();
            c.arc(7, 11, 8, Math.PI * 1.16, Math.PI * 1.84);
            c.stroke();
            c.beginPath();
            c.arc(7, 11, 5, Math.PI * 1.2, Math.PI * 1.8);
            c.stroke();
            c.beginPath();
            c.arc(7, 11, 2, Math.PI * 1.25, Math.PI * 1.75);
            c.stroke();
            circle(7, 12.3, 0.45);
        } else if (name === "power") {
            c.beginPath();
            c.arc(7, 7.5, 5.5, Math.PI * 1.75, Math.PI * 1.25);
            c.stroke();
            line(7, 0.5, 7, 7);
        } else if (name === "battery") {
            c.strokeRect(1.5, 3.5, 10.5, 7);
            c.fillStyle = root.stroke;
            c.fillRect(12, 5.5, 1.5, 3);
        } else if (name === "calendar") {
            c.strokeRect(1, 2.5, 12, 10);
            line(1, 5, 13, 5);
            line(4, 0.8, 4, 3.5);
            line(10, 0.8, 10, 3.5);
        } else if (name === "refresh") {
            c.beginPath();
            c.arc(7, 7, 5, Math.PI * 0.2, Math.PI * 1.8);
            c.stroke();
            line(10.6, 0.8, 12.8, 1);
            line(12.8, 1, 12.8, 3.3);
        } else if (name === "lock") {
            c.strokeRect(1.5, 6, 11, 7);
            c.beginPath();
            c.arc(7, 6, 3.5, Math.PI, Math.PI * 2);
            c.stroke();
        } else if (name === "check") {
            line(2, 7.5, 5.5, 11);
            line(5.5, 11, 12.5, 3);
        } else if (name === "left") {
            line(9.5, 2, 4.5, 7);
            line(4.5, 7, 9.5, 12);
        } else if (name === "right") {
            line(4.5, 2, 9.5, 7);
            line(9.5, 7, 4.5, 12);
        } else if (name === "logout") {
            c.strokeRect(1, 1, 6, 12);
            line(6, 7, 13, 7);
            line(10, 4, 13, 7);
            line(10, 10, 13, 7);
        } else if (name === "bolt") {
            c.beginPath();
            c.moveTo(8, 0.5);
            c.lineTo(3, 8);
            c.lineTo(7, 8);
            c.lineTo(5.5, 13.5);
            c.lineTo(11, 6);
            c.lineTo(7, 6);
            c.closePath();
            c.fillStyle = root.stroke;
            c.fill();
        } else if (name === "volume") {
            c.beginPath();
            c.moveTo(1.5, 5);
            c.lineTo(4, 5);
            c.lineTo(8, 2);
            c.lineTo(8, 12);
            c.lineTo(4, 9);
            c.lineTo(1.5, 9);
            c.closePath();
            c.stroke();
            c.beginPath();
            c.arc(7, 7, 4, -Math.PI / 3, Math.PI / 3);
            c.stroke();
            c.beginPath();
            c.arc(7, 7, 6, -Math.PI / 3, Math.PI / 3);
            c.stroke();
        } else if (name === "volumeMuted") {
            c.beginPath();
            c.moveTo(1.5, 5);
            c.lineTo(4, 5);
            c.lineTo(8, 2);
            c.lineTo(8, 12);
            c.lineTo(4, 9);
            c.lineTo(1.5, 9);
            c.closePath();
            c.stroke();
            line(10, 5, 13, 9);
            line(13, 5, 10, 9);
        } else if (name === "sun") {
            circle(7, 7, 3.2);
            line(7, 0.7, 7, 2.1);
            line(7, 11.9, 7, 13.3);
            line(0.7, 7, 2.1, 7);
            line(11.9, 7, 13.3, 7);
            line(2.5, 2.5, 3.5, 3.5);
            line(10.5, 10.5, 11.5, 11.5);
            line(2.5, 11.5, 3.5, 10.5);
            line(10.5, 3.5, 11.5, 2.5);
        }
    }
    onStrokeChanged: requestPaint()
}
