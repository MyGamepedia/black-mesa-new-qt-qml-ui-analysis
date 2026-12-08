import QtQuick 2.9

// Five-pointed star, filled or as an outline: marks favorite servers.
Canvas { id: star
    property color color: "white"
    property bool filled: true

    onColorChanged: requestPaint()
    onFilledChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        var context = getContext("2d");
        context.reset();

        var lineWidth = Math.max(1, width / 12);
        var outerRadius = Math.min(width, height) / 2 - lineWidth;
        var innerRadius = outerRadius * 0.45;
        var centerX = width / 2;
        var centerY = height / 2 + outerRadius * 0.08;

        context.beginPath();

        for (var point = 0; point < 10; ++point) {
            var radius = point % 2 === 0 ? outerRadius : innerRadius;
            var angle = -Math.PI / 2 + point * Math.PI / 5;
            var x = centerX + radius * Math.cos(angle);
            var y = centerY + radius * Math.sin(angle);

            if (point === 0) {
                context.moveTo(x, y);
            } else {
                context.lineTo(x, y);
            }
        }

        context.closePath();
        context.lineJoin = "round";

        if (filled) {
            context.fillStyle = color;
            context.fill();
        }

        context.lineWidth = lineWidth;
        context.strokeStyle = color;
        context.stroke();
    }
}
