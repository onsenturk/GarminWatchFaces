import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

//! Virtual cockpit: the time across the top and two round dials side by side, steps toward
//! the goal on the left and projected calories on the right, each with a red sweep up to a
//! white pointer and its value in the middle. Battery sits between them at the bottom.
class VirtualCockpitView extends DashView {
    private const START = 225;
    private const SWEEP = 270;
    private const RED = 0xE5001C;
    private const GREY = 0x8C8C8C;
    private const DIM = 0x3A3A3A;
    private const KCAL_FULL = 4000.0;

    private var _time as FontType;
    private var _value as FontType;
    private var _label as FontType;
    private var _small as FontType;
    private var _stepsText as String = "";
    private var _kcalText as String = "";
    private var _battText as String = "";

    function initialize() {
        DashView.initialize();
        _time = WatchUi.loadResource(Rez.Fonts.Time) as FontType;
        _value = WatchUi.loadResource(Rez.Fonts.Value) as FontType;
        _label = WatchUi.loadResource(Rez.Fonts.Label) as FontType;
        _small = WatchUi.loadResource(Rez.Fonts.Small) as FontType;
    }

    function prepare() as Void {
        _stepsText = data.steps.format("%d");
        _kcalText = orDash(data.calories);
        _battText = batteryText();
    }

    function drawFace(dc as Dc) as Void {
        var r = size / 2;
        var date = dayText + " " + monthText;
        text(dc, cx, cy - r * 0.74, fontFor(date, _label, Graphics.FONT_XTINY), date, GREY, CENTER);
        hit(AREA_CALENDAR, cx - r * 0.4, cy - r * 0.86, cx + r * 0.4, cy - r * 0.62);
        text(dc, cx, cy - r * 0.42, _time, timeText, Graphics.COLOR_WHITE, CENTER);

        var y = cy + r * 0.24;
        var kcal = data.calories;
        dial(dc, cx - r * 0.47, y, r * 0.42, stepsFraction(1.0), _stepsText, "STEPS");
        dial(dc, cx + r * 0.47, y, r * 0.42, kcal != null ? clamp01(kcal / KCAL_FULL) : 0.0, _kcalText, "KCAL");
        hitCircle(AREA_STEPS, cx - r * 0.47, y, r * 0.42);
        hitCircle(AREA_CALORIES, cx + r * 0.47, y, r * 0.42);

        text(dc, cx, cy + r * 0.72, _small, "BATT", GREY, CENTER);
        text(dc, cx, cy + r * 0.83, _label, _battText, Graphics.COLOR_WHITE, CENTER);
        hitCircle(AREA_BATTERY, cx, cy + r * 0.78, r * 0.13);
    }

    private function dial(dc as Dc, x as Numeric, y as Numeric, radius as Float, fraction as Float, value as String,
            label as String) as Void {
        var c = [x.toNumber(), y.toNumber()] as Array<Number>;
        Gauge.band(dc, c, radius * 0.97, 2, START, SWEEP, 0.0, 1.0, DIM);
        Gauge.ticks(dc, c, radius * 0.84, radius * 0.93, START, SWEEP, 11, 2, GREY);
        Gauge.band(dc, c, radius * 0.76, px(0.016), START, SWEEP, 0.0, 1.0, DIM);
        Gauge.band(dc, c, radius * 0.76, px(0.016), START, SWEEP, 0.0, fraction, RED);
        var a = Gauge.angle(START, SWEEP, fraction);
        Gauge.needle(dc, c, a, radius * 0.66, radius * 0.97, px(0.016), Graphics.COLOR_WHITE);
        text(dc, x, y, _value, value, Graphics.COLOR_WHITE, CENTER);
        text(dc, x, y + radius * 0.34, _small, label, GREY, CENTER);
    }
}
