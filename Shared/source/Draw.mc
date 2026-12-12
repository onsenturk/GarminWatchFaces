import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

//! Drawing primitives for the watch face. Angles are degrees counter-clockwise
//! from 3 o'clock, the same convention as Dc.drawArc.
module Draw {

    const COLOR_SUN = 0xFFAA00;
    const COLOR_MOON = 0xFFFFAA;
    const COLOR_CLOUD = 0xDDDDDD;
    const COLOR_RAIN = 0x00AAFF;
    const COLOR_SNOW = 0xFFFFFF;
    const COLOR_BOLT = 0xFFDD00;
    const COLOR_FOG = 0xAAAAAA;

    function polar(cx as Numeric, cy as Numeric, radius as Numeric, degrees as Numeric) as Point2D {
        var radians = degrees * Math.PI / 180.0;
        return [cx + radius * Math.cos(radians), cy - radius * Math.sin(radians)] as Point2D;
    }

    //! Dashed gauge of `count` segments starting at `start` and sweeping `span` degrees
    //! (negative = clockwise). `circle` is [cx, cy, outer radius, start width, end width]: the
    //! dashes share their outer edge and change width evenly from the first to the last.
    //! `colors` is [from, to, dim]: filled segments get a gradient that runs along the whole
    //! gauge, so a segment's color always tells its position; the rest use `dim`. (Older
    //! watches allow at most 9 arguments per call, hence the arrays.)
    function dashedArc(dc as Dc, circle as Array<Number>, start as Numeric, span as Numeric, count as Number,
            fraction as Float, colors as Array<Number>) as Void {
        dashes(dc, circle, start, span, count, fraction, colors, false);
    }

    //! dashedArc whose filled dashes take the solid color of their band instead of a gradient:
    //! `colors` is [band 1, ..., band n, dim] and the bands split the gauge into equal parts.
    function bandedArc(dc as Dc, circle as Array<Number>, start as Numeric, span as Numeric, count as Number,
            fraction as Float, colors as Array<Number>) as Void {
        dashes(dc, circle, start, span, count, fraction, colors, true);
    }

    function dashes(dc as Dc, circle as Array<Number>, start as Numeric, span as Numeric, count as Number,
            fraction as Float, colors as Array<Number>, banded as Boolean) as Void {
        var bands = colors.size() - 1;
        var step = span.toFloat() / count;
        var gap = (step < 0 ? -step : step) * 0.3;
        var filled = (fraction * count + 0.5).toNumber();
        for (var i = 0; i < count; i++) {
            var t = count > 1 ? i.toFloat() / (count - 1) : 0.0;
            var width = dashWidth(circle, t);
            var a = start + step * i;
            var b = a + step;
            var low = (a < b ? a : b) + gap / 2;
            var high = (a < b ? b : a) - gap / 2;
            var color = colors[bands];
            if (i < filled) {
                color = banded ? colors[i * bands / count] : blend(colors[0], colors[1], t);
            }
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(width);
            dc.drawArc(circle[0], circle[1], circle[2] - width / 2.0, Graphics.ARC_COUNTER_CLOCKWISE,
                normalize(low), normalize(high));
        }
    }

    //! Dash width `t` of the way (0-1) along a dashedArc `circle`.
    function dashWidth(circle as Array<Number>, t as Float) as Number {
        return (circle[3] + (circle[4] - circle[3]) * t + 0.5).toNumber();
    }

    //! Short line across a gauge marking the current value.
    function tick(dc as Dc, cx as Number, cy as Number, radius as Number, halfLength as Number,
            degrees as Numeric, width as Number, color as Number) as Void {
        var inner = polar(cx, cy, radius - halfLength, degrees);
        var outer = polar(cx, cy, radius + halfLength, degrees);
        dc.setPenWidth(width);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawLine(inner[0], inner[1], outer[0], outer[1]);
    }

    //! Small triangle whose tip points away from the center, ending at `tipRadius`.
    function outwardTriangle(dc as Dc, cx as Number, cy as Number, tipRadius as Number, size as Number,
            degrees as Numeric, color as Number) as Void {
        var baseRadius = tipRadius - size;
        var spread = size * 0.6 / baseRadius * 180.0 / Math.PI;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([
            polar(cx, cy, tipRadius, degrees),
            polar(cx, cy, baseRadius, degrees + spread),
            polar(cx, cy, baseRadius, degrees - spread)
        ] as Array<Point2D>);
    }

    function triangle(dc as Dc, x as Number, y as Number, size as Number, up as Boolean, color as Number) as Void {
        var half = size / 2;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (up) {
            dc.fillPolygon([[x, y + half], [x + size, y + half], [x + half, y - half]] as Array<Point2D>);
        } else {
            dc.fillPolygon([[x, y - half], [x + size, y - half], [x + half, y + half]] as Array<Point2D>);
        }
    }

    //! Garmin's recovery symbol, `size` across and centered on (x, y): a counter-clockwise
    //! arrow circling a dot, open at the lower left with the arrowhead at 9 o'clock.
    function recoveryIcon(dc as Dc, x as Number, y as Number, size as Number, color as Number) as Void {
        var radius = size * 0.4;
        var stroke = (radius * 0.45 + 0.5).toNumber();
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(stroke < 1 ? 1 : stroke);
        dc.drawArc(x, y, radius, Graphics.ARC_CLOCKWISE, 180, 236);
        // Arrowhead pointing down, the direction of travel at 9 o'clock.
        var left = x - radius;
        var half = radius * 0.6;
        dc.fillPolygon([[left - half, y], [left + half, y], [left, y + radius * 0.65]] as Array<Point2D>);
        dc.fillCircle(x, y, radius * 0.34);
    }

    //! Garmin's Body Battery symbol, `size` across and centered on (x, y): a figure with raised
    //! arms inside a broken ring that is open on the right.
    function bodyBatteryIcon(dc as Dc, x as Number, y as Number, size as Number, color as Number) as Void {
        var outer = size / 2.0;
        var stroke = pen(outer * 0.26);
        var radius = outer - stroke / 2.0;
        // Four dashes from the upper right over the top to the lower left; gaps of 1.5 px or more.
        var gap = 86.0 / radius;
        if (gap < 7.0) {
            gap = 7.0;
        }
        var ends = [24, 112, 181, 223, 253] as Array<Number>;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(stroke);
        for (var i = 0; i < 4; i++) {
            dc.drawArc(x, y, radius, Graphics.ARC_COUNTER_CLOCKWISE,
                i > 0 ? ends[i] + gap / 2 : ends[i], i < 3 ? ends[i + 1] - gap / 2 : ends[i + 1]);
        }
        // Head at the center, arms raised in a V, body down to the bottom of the ring.
        var cx = x + outer * 0.05;
        dc.fillCircle(cx, y + outer * 0.04, outer * 0.19);
        dc.setPenWidth(pen(outer * 0.19));
        dc.drawLine(cx - outer * 0.2, y + outer * 0.46, cx - outer * 0.56, y + outer * 0.08);
        dc.drawLine(cx + outer * 0.2, y + outer * 0.46, cx + outer * 0.56, y + outer * 0.08);
        dc.fillPolygon([
            [cx - outer * 0.24, y + outer * 0.4],
            [cx + outer * 0.24, y + outer * 0.4],
            [cx + outer * 0.17, y + outer * 0.98],
            [cx - outer * 0.17, y + outer * 0.98]
        ] as Array<Point2D>);
    }

    //! Weather icon about `size` across, centered on (x, y), for a FaceData WEATHER_* kind.
    //! Clear and partly cloudy skies show the moon at night.
    function weather(dc as Dc, x as Number, y as Number, size as Number, kind as Number, night as Boolean) as Void {
        var s = size.toFloat();
        if (kind == WEATHER_CLEAR) {
            sky(dc, x, y, s, night);
        } else if (kind == WEATHER_PARTLY) {
            // Sun or moon peeking out at the upper left, like ⛅.
            sky(dc, x - s * 0.17, y - s * 0.16, s * 0.7, night);
            cloud(dc, x + s * 0.08, y + s * 0.12, s * 0.8, true);
        } else if (kind == WEATHER_CLOUDY) {
            cloud(dc, x, y, s, false);
        } else if (kind == WEATHER_WIND) {
            wind(dc, x, y, s);
        } else if (kind == WEATHER_FOG) {
            dc.setColor(COLOR_FOG, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(pen(s * 0.1));
            dc.drawLine(x - s * 0.44, y - s * 0.24, x + s * 0.3, y - s * 0.24);
            dc.drawLine(x - s * 0.3, y, x + s * 0.44, y);
            dc.drawLine(x - s * 0.44, y + s * 0.24, x + s * 0.3, y + s * 0.24);
        } else {
            // Rain, snow, sleet or a storm: a cloud with what falls from it.
            cloud(dc, x, y - s * 0.16, s, false);
            if (kind == WEATHER_STORM) {
                dc.setColor(COLOR_BOLT, Graphics.COLOR_TRANSPARENT);
                dc.fillPolygon([
                    [x + s * 0.1, y + s * 0.04],
                    [x - s * 0.15, y + s * 0.3],
                    [x - s * 0.01, y + s * 0.3],
                    [x - s * 0.1, y + s * 0.52],
                    [x + s * 0.18, y + s * 0.22],
                    [x + s * 0.04, y + s * 0.22]
                ] as Array<Point2D>);
                return;
            }
            dc.setPenWidth(pen(s * 0.08));
            for (var i = -1; i <= 1; i++) {
                var dx = x + s * 0.26 * i;
                if (kind == WEATHER_SNOW || (kind == WEATHER_SLEET && i == 0)) {
                    dc.setColor(COLOR_SNOW, Graphics.COLOR_TRANSPARENT);
                    dc.fillCircle(dx, y + (i == 0 ? s * 0.4 : s * 0.28), s * 0.07);
                } else {
                    dc.setColor(COLOR_RAIN, Graphics.COLOR_TRANSPARENT);
                    dc.drawLine(dx + s * 0.05, y + s * 0.2, dx - s * 0.05, y + s * 0.44);
                }
            }
        }
    }

    //! The sun, or the moon at night, about `size` across and centered on (x, y).
    function sky(dc as Dc, x as Numeric, y as Numeric, size as Float, night as Boolean) as Void {
        if (night) {
            dc.setColor(COLOR_MOON, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x, y, size * 0.36);
            // The face is black, so a black disc cuts out the crescent.
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.fillCircle(x + size * 0.18, y - size * 0.14, size * 0.3);
            return;
        }
        dc.setColor(COLOR_SUN, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, size * 0.2);
        dc.setPenWidth(pen(size * 0.08));
        for (var i = 0; i < 8; i++) {
            var inner = polar(x, y, size * 0.3, i * 45);
            var outer = polar(x, y, size * 0.46, i * 45);
            dc.drawLine(inner[0], inner[1], outer[0], outer[1]);
        }
    }

    //! Cloud `width` across, centered on (x, y). `edge` outlines it in black so it stands out
    //! in front of the sun or moon.
    function cloud(dc as Dc, x as Numeric, y as Numeric, width as Float, edge as Boolean) as Void {
        if (edge) {
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            puffs(dc, x, y, width, pen(width * 0.07));
        }
        dc.setColor(COLOR_CLOUD, Graphics.COLOR_TRANSPARENT);
        puffs(dc, x, y, width, 0);
    }

    //! A flat-bottomed base and two round puffs, grown by `grow` pixels for the outline.
    function puffs(dc as Dc, x as Numeric, y as Numeric, width as Float, grow as Number) as Void {
        dc.fillRoundedRectangle(x - width * 0.5 - grow, y - grow, width + 2 * grow, width * 0.3 + 2 * grow,
            width * 0.15 + grow);
        dc.fillCircle(x - width * 0.2, y + width * 0.02, width * 0.2 + grow);
        dc.fillCircle(x + width * 0.08, y - width * 0.04, width * 0.27 + grow);
    }

    //! Three gusts, the top and bottom ones curling at their ends.
    function wind(dc as Dc, x as Number, y as Number, size as Float) as Void {
        var curl = size * 0.12;
        dc.setColor(COLOR_CLOUD, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(pen(size * 0.08));
        dc.drawLine(x - size * 0.46, y - size * 0.16, x + size * 0.18, y - size * 0.16);
        dc.drawArc(x + size * 0.18, y - size * 0.16 - curl, curl, Graphics.ARC_COUNTER_CLOCKWISE, 270, 150);
        dc.drawLine(x - size * 0.46, y + size * 0.04, x + size * 0.4, y + size * 0.04);
        dc.drawLine(x - size * 0.3, y + size * 0.24, x + size * 0.12, y + size * 0.24);
        dc.drawArc(x + size * 0.12, y + size * 0.24 + curl, curl, Graphics.ARC_CLOCKWISE, 90, 210);
    }

    //! Pen width for a stroke `width` pixels wide, at least 1.
    function pen(width as Float) as Number {
        var rounded = (width + 0.5).toNumber();
        return rounded < 1 ? 1 : rounded;
    }

    //! Garmin's notifications symbol, about `size` across and centered on (x, y): a rounded
    //! square speech bubble with its tail at the lower left and three dots inside.
    function notificationIcon(dc as Dc, x as Number, y as Number, size as Number, color as Number) as Void {
        var s = size.toFloat();
        var top = y - s * 0.38;
        var bottom = y + s * 0.26;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillRoundedRectangle(x - s * 0.46, top, s * 0.92, bottom - top, s * 0.16);
        dc.fillPolygon([
            [x - s * 0.34, bottom - 1],
            [x - s * 0.1, bottom - 1],
            [x - s * 0.36, y + s * 0.46]
        ] as Array<Point2D>);
        // The face is black, so black dots cut through the bubble.
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        var dotY = (top + bottom) / 2;
        for (var i = -1; i <= 1; i++) {
            dc.fillCircle(x + s * 0.24 * i, dotY, s * 0.075);
        }
    }

    //! Half sun on the horizon, `size` across and centered on (x, y), with an arrow under the
    //! horizon pointing up for sunrise or down for sunset.
    function sunEvent(dc as Dc, x as Number, y as Number, size as Number, rise as Boolean, color as Number) as Void {
        var s = size.toFloat();
        var horizon = y + s * 0.08;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, horizon, s * 0.2);
        dc.setPenWidth(pen(s * 0.08));
        for (var i = 0; i < 5; i++) {
            var inner = polar(x, horizon, s * 0.29, i * 45);
            var outer = polar(x, horizon, s * 0.44, i * 45);
            dc.drawLine(inner[0], inner[1], outer[0], outer[1]);
        }
        // Cut the disc at the horizon; the face is black.
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x - s * 0.25, horizon, s * 0.5, s * 0.22);
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x - s * 0.5, horizon, s, pen(s * 0.08));
        var tip = s * 0.18;
        var arrowY = horizon + s * 0.3;
        triangle(dc, (x - tip / 2).toNumber(), arrowY.toNumber(), tip.toNumber(), rise, color);
    }

    //! Garmin's steps symbol, two shoe prints about `size` tall centered on (x, y): each a broad
    //! forefoot over a narrower heel, the left print a step ahead of the right.
    function footprints(dc as Dc, x as Number, y as Number, size as Number, color as Number) as Void {
        var s = size.toFloat();
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        shoePrint(dc, x - s * 0.19, y - s * 0.1, s);
        shoePrint(dc, x + s * 0.19, y + s * 0.1, s);
    }

    function shoePrint(dc as Dc, x as Float, y as Float, s as Float) as Void {
        var foot = s * 0.8;
        var front = s * 0.16;
        var heel = s * 0.12;
        // The heel overlaps the forefoot, leaving a narrow waist like a shoe sole.
        dc.fillEllipse(x, y - foot * 0.14, front < 1 ? 1 : front, foot * 0.3);
        dc.fillEllipse(x, y + foot * 0.26, heel < 1 ? 1 : heel, foot * 0.2);
    }

    //! Battery outline with a fill proportional to `level` (0-100), `batteryWidth` wide.
    function battery(dc as Dc, x as Number, y as Number, height as Number, level as Number,
            outline as Number, fill as Number) as Void {
        var width = height * 2;
        var stroke = batteryStroke(height);
        var top = y - height / 2;
        dc.setColor(outline, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x, top, width, height);
        dc.fillRectangle(x + width, y - height / 4, stroke + 1, height / 2);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x + stroke, top + stroke, width - 2 * stroke, height - 2 * stroke);
        var inner = width - 4 * stroke;
        var filled = inner * (level < 0 ? 0 : (level > 100 ? 100 : level)) / 100;
        if (filled > 0) {
            dc.setColor(fill, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x + 2 * stroke, top + 2 * stroke, filled, height - 4 * stroke);
        }
    }

    function batteryWidth(height as Number) as Number {
        return height * 2 + batteryStroke(height) + 1;
    }

    function batteryStroke(height as Number) as Number {
        return height / 6 > 1 ? height / 6 : 1;
    }

    function blend(from as Number, to as Number, t as Float) as Number {
        var r = (from >> 16) & 0xFF;
        var g = (from >> 8) & 0xFF;
        var b = from & 0xFF;
        r += ((((to >> 16) & 0xFF) - r) * t).toNumber();
        g += ((((to >> 8) & 0xFF) - g) * t).toNumber();
        b += (((to & 0xFF) - b) * t).toNumber();
        return (r << 16) | (g << 8) | b;
    }

    function normalize(value as Numeric) as Float {
        var degrees = value.toFloat();
        while (degrees < 0) {
            degrees += 360.0;
        }
        while (degrees >= 360) {
            degrees -= 360.0;
        }
        return degrees;
    }
}
