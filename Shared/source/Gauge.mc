import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

//! Instrument-cluster drawing: dial ticks, numerals, needles, arcs and segment bars.
//! Angles are degrees counter-clockwise from 3 o'clock; a dial runs clockwise from `start`
//! through `sweep` degrees, so `fraction` f sits at start - sweep * f.
module Gauge {

    function angle(start as Numeric, sweep as Numeric, fraction as Float) as Float {
        return (start - sweep * fraction).toFloat();
    }

    //! `count` evenly spaced ticks between two radii.
    function ticks(dc as Dc, c as Array<Number>, inner as Numeric, outer as Numeric, start as Numeric, sweep as Numeric,
            count as Number, width as Number, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(width);
        for (var i = 0; i < count; i++) {
            var a = angle(start, sweep, count > 1 ? i.toFloat() / (count - 1) : 0.0);
            var p = Draw.polar(c[0], c[1], inner, a);
            var q = Draw.polar(c[0], c[1], outer, a);
            dc.drawLine(p[0], p[1], q[0], q[1]);
        }
    }

    //! Labels evenly spaced around a dial, centered on `radius`.
    function numerals(dc as Dc, c as Array<Number>, radius as Numeric, start as Numeric, sweep as Numeric,
            labels as Array<String>, font as FontType, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        var n = labels.size();
        for (var i = 0; i < n; i++) {
            var p = Draw.polar(c[0], c[1], radius, angle(start, sweep, n > 1 ? i.toFloat() / (n - 1) : 0.0));
            dc.drawText(p[0], p[1], font, labels[i], Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
    }

    //! Tapered needle from `from` to `to` radius, `width` wide at its base.
    function needle(dc as Dc, c as Array<Number>, degrees as Numeric, from as Numeric, to as Numeric, width as Numeric,
            color as Number) as Void {
        var radians = degrees * Math.PI / 180.0;
        var ux = Math.cos(radians);
        var uy = -Math.sin(radians);
        var base = width / 2.0;
        var tip = width / 6.0;
        var bx = c[0] + ux * from;
        var by = c[1] + uy * from;
        var tx = c[0] + ux * to;
        var ty = c[1] + uy * to;
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.fillPolygon([
            [bx - uy * base, by + ux * base],
            [tx - uy * tip, ty + ux * tip],
            [tx + uy * tip, ty - ux * tip],
            [bx + uy * base, by - ux * base]
        ] as Array<Point2D>);
    }

    //! Arc band centered on `radius` from fraction `from` to `to` of a dial.
    function band(dc as Dc, c as Array<Number>, radius as Numeric, width as Number, start as Numeric, sweep as Numeric,
            from as Float, to as Float, color as Number) as Void {
        if (to <= from) {
            return;
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(width);
        dc.drawArc(c[0], c[1], radius, Graphics.ARC_CLOCKWISE,
            Draw.normalize(angle(start, sweep, from)), Draw.normalize(angle(start, sweep, to)));
    }

    //! Full circle outline.
    function ring(dc as Dc, c as Array<Number>, radius as Numeric, width as Number, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(width);
        dc.drawCircle(c[0], c[1], radius);
    }

    //! Dial segments as quads between two radii; the first `filled` take colors[i * bands / count]
    //! of `colors` (all but the last), the rest the last color.
    function segments(dc as Dc, c as Array<Number>, inner as Numeric, outer as Numeric, start as Numeric,
            sweep as Numeric, count as Number, filled as Number, colors as Array<Number>) as Void {
        var bands = colors.size() - 1;
        var step = sweep.toFloat() / count;
        var gap = step * 0.22;
        for (var i = 0; i < count; i++) {
            var a = start - step * i - gap / 2;
            var b = a - step + gap;
            var p1 = Draw.polar(c[0], c[1], inner, a);
            var p2 = Draw.polar(c[0], c[1], outer, a);
            var p3 = Draw.polar(c[0], c[1], outer, b);
            var p4 = Draw.polar(c[0], c[1], inner, b);
            dc.setColor(i < filled ? colors[i * bands / count] : colors[bands], Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([p1, p2, p3, p4] as Array<Point2D>);
        }
    }

    //! Regular hexagon of circumradius `r` centered on (x, y); flat-topped unless `pointy`.
    function hexagon(dc as Dc, x as Numeric, y as Numeric, r as Numeric, pointy as Boolean, filled as Boolean,
            width as Number, color as Number) as Void {
        var pts = [] as Array<Point2D>;
        for (var i = 0; i < 6; i++) {
            pts.add(Draw.polar(x, y, r, (pointy ? 90 : 0) + 60 * i));
        }
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (filled) {
            dc.fillPolygon(pts);
            return;
        }
        dc.setPenWidth(width);
        for (var i = 0; i < 6; i++) {
            var q = pts[(i + 1) % 6];
            dc.drawLine(pts[i][0], pts[i][1], q[0], q[1]);
        }
    }

    //! Horizontal bar `w` × `h` at (x, y) (top left), `fraction` filled from the left.
    function bar(dc as Dc, x as Numeric, y as Numeric, w as Numeric, h as Numeric, fraction as Float, fill as Number,
            track as Number) as Void {
        dc.setColor(track, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(x, y, w, h);
        var f = fraction < 0 ? 0.0 : (fraction > 1 ? 1.0 : fraction);
        if (f > 0) {
            dc.setColor(fill, Graphics.COLOR_TRANSPARENT);
            dc.fillRectangle(x, y, w * f, h);
        }
    }
}
