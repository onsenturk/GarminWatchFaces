import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

//! Digital motorsport cluster: a shift-light arc across the top fills with steps (white, then
//! orange, then red near the goal), the hour sits big in a "gear" box with the minutes and
//! date beside it, and fuel-gauge bars show battery and body battery above the calories.
class MotorsportClusterView extends DashView {
    private const SEGMENTS = 20;
    private const ORANGE = 0xFF6A00;
    private const GREY = 0x8A8A8A;
    private const TRACK = 0x2A2A2A;

    private var _big as FontType;
    private var _time as FontType;
    private var _label as FontType;
    private var _small as FontType;
    private var _c as Array<Number> = [0, 0] as Array<Number>;
    private var _lights as Array<Number> = [] as Array<Number>;
    private var _stepsText as String = "";
    private var _kcalText as String = "";
    private var _bodyText as String = "";
    private var _battText as String = "";

    function initialize() {
        DashView.initialize();
        _big = WatchUi.loadResource(Rez.Fonts.Big) as FontType;
        _time = WatchUi.loadResource(Rez.Fonts.Time) as FontType;
        _label = WatchUi.loadResource(Rez.Fonts.Label) as FontType;
        _small = WatchUi.loadResource(Rez.Fonts.Small) as FontType;
        for (var i = 0; i < SEGMENTS; i++) {
            _lights.add(i < 12 ? 0xF0F0F0 : (i < 17 ? ORANGE : 0xFF1E1E));
        }
        _lights.add(TRACK);
    }

    function layoutFace(dc as Dc) as Void {
        _c = [cx, cy] as Array<Number>;
    }

    function prepare() as Void {
        _stepsText = data.steps.format("%d");
        _kcalText = orDash(data.calories);
        _bodyText = orDash(data.bodyBattery);
        _battText = data.battery.format("%d") + "%";
    }

    function drawFace(dc as Dc) as Void {
        var r = size / 2;
        var lit = (stepsFraction(1.0) * SEGMENTS + 0.5).toNumber();
        Gauge.segments(dc, _c, r * 0.8, r * 0.95, 150, 120, SEGMENTS, lit, _lights);
        text(dc, cx, cy - r * 0.66, _small, "STEPS", GREY, CENTER);
        text(dc, cx, cy - r * 0.53, _label, _stepsText, Graphics.COLOR_WHITE, CENTER);
        hit(AREA_STEPS, cx - r * 0.6, 0, cx + r * 0.6, cy - r * 0.45);

        // Gear box with the hour, minutes and date to its right.
        var gx = cx - r * 0.2;
        var gy = cy - r * 0.02;
        var w = dc.getTextWidthInPixels(hourText, _big) + px(0.05);
        var h = dc.getFontHeight(_big) + px(0.02);
        dc.setColor(ORANGE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(px(0.01));
        dc.drawRoundedRectangle(gx - w / 2, gy - h / 2, w, h, px(0.02));
        text(dc, gx, gy, _big, hourText, Graphics.COLOR_WHITE, CENTER);
        var mx = gx + w / 2 + px(0.025);
        text(dc, mx, gy - h * 0.18, _time, minuteText, Graphics.COLOR_WHITE, LEFT);
        text(dc, mx + px(0.005), gy + h * 0.28, fontFor(dayText, _small, Graphics.FONT_XTINY), dayText, GREY, LEFT);
        text(dc, mx + px(0.005), gy + h * 0.42, fontFor(monthText, _small, Graphics.FONT_XTINY), monthText, GREY, LEFT);
        hit(AREA_CALENDAR, mx, gy + h * 0.18, mx + px(0.16), gy + h / 2);

        fuel(dc, cy + r * 0.45, "BATT", _battText, data.battery / 100.0, ORANGE);
        hit(AREA_BATTERY, cx - r * 0.56, cy + r * 0.36, cx + r * 0.56, cy + r * 0.52);
        var body = data.bodyBattery;
        fuel(dc, cy + r * 0.63, "BODY", _bodyText, body != null ? body / 100.0 : 0.0, Graphics.COLOR_WHITE);
        hit(AREA_BODY_BATTERY, cx - r * 0.56, cy + r * 0.54, cx + r * 0.56, cy + r * 0.7);
        text(dc, cx - px(0.01), cy + r * 0.82, _label, _kcalText, ORANGE, RIGHT);
        text(dc, cx + px(0.01), cy + r * 0.82, _small, "KCAL", GREY, LEFT);
        hit(AREA_CALORIES, cx - r * 0.3, cy + r * 0.72, cx + r * 0.3, cy + r * 0.92);
    }

    //! Label and value over a thin bar.
    private function fuel(dc as Dc, y as Numeric, label as String, value as String, fraction as Float,
            color as Number) as Void {
        var half = size * 0.27;
        text(dc, cx - half, y - size * 0.025, _small, label, GREY, LEFT);
        text(dc, cx + half, y - size * 0.025, _small, value, Graphics.COLOR_WHITE, RIGHT);
        Gauge.bar(dc, cx - half, y + size * 0.008, half * 2, px(0.014), fraction, color, TRACK);
    }
}
