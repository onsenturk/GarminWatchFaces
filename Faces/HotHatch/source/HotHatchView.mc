import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

//! Hot hatch: a red minute track around the bezel, a huge condensed time, and a slanted
//! segment tachometer bar that fills red with steps, white past 80 % of the goal. Battery,
//! calories and today's high temperature sit underneath.
class HotHatchView extends DashView {
    private const RED = 0xD50000;
    private const DARK_RED = 0x5A0000;
    private const GREY = 0x8A8A8A;
    private const TRACK = 0x262626;
    private const BAR_SEGMENTS = 16;

    private var _time as FontType;
    private var _label as FontType;
    private var _small as FontType;
    private var _c as Array<Number> = [0, 0] as Array<Number>;
    private var _stepsText as String = "";
    private var _goalText as String = "";
    private var _kcalText as String = "";
    private var _battText as String = "";
    private var _tempText as String = "";

    function initialize() {
        DashView.initialize();
        _time = WatchUi.loadResource(Rez.Fonts.Time) as FontType;
        _label = WatchUi.loadResource(Rez.Fonts.Label) as FontType;
        _small = WatchUi.loadResource(Rez.Fonts.Small) as FontType;
    }

    function layoutFace(dc as Dc) as Void {
        _c = [cx, cy] as Array<Number>;
    }

    function prepare() as Void {
        _stepsText = data.steps.format("%d");
        _goalText = data.stepGoal.format("%d");
        _kcalText = orDash(data.calories);
        _battText = batteryText();
        _tempText = tempText(data.tempHigh);
    }

    function drawFace(dc as Dc) as Void {
        var r = size / 2;
        Gauge.ticks(dc, _c, r * 0.92, r * 0.97, 90, -354, 60, 2, DARK_RED);
        Gauge.ticks(dc, _c, r * 0.89, r * 0.97, 90, -330, 12, 4, RED);

        var date = dayText + " " + monthText;
        text(dc, cx, cy - r * 0.62, fontFor(date, _label, Graphics.FONT_XTINY), date, RED, CENTER);
        hit(AREA_CALENDAR, cx - r * 0.4, cy - r * 0.75, cx + r * 0.4, cy - r * 0.5);
        text(dc, cx, cy - r * 0.16, _time, timeText, Graphics.COLOR_WHITE, CENTER);

        // Slanted segment bar.
        var left = cx - r * 0.62;
        var width = r * 1.24;
        var top = cy + r * 0.27;
        var h = r * 0.1;
        var slant = h * 0.45;
        var step = width / BAR_SEGMENTS;
        var lit = (stepsFraction(1.0) * BAR_SEGMENTS + 0.5).toNumber();
        for (var i = 0; i < BAR_SEGMENTS; i++) {
            var x = left + step * i;
            dc.setColor(i >= lit ? TRACK : (i < BAR_SEGMENTS * 4 / 5 ? RED : Graphics.COLOR_WHITE),
                Graphics.COLOR_TRANSPARENT);
            dc.fillPolygon([
                [x + slant, top], [x + step * 0.78 + slant, top],
                [x + step * 0.78, top + h], [x, top + h]
            ] as Array<Point2D>);
        }
        text(dc, left, top + h + r * 0.09, _small, "0", GREY, LEFT);
        text(dc, cx, top + h + r * 0.09, _small, "STEPS " + _stepsText, Graphics.COLOR_WHITE, CENTER);
        text(dc, left + width, top + h + r * 0.09, _small, _goalText, GREY, RIGHT);
        hit(AREA_STEPS, left, top - h, left + width, top + h + r * 0.16);

        var y = cy + r * 0.66;
        readout(dc, cx - r * 0.32, y, "BATT", _battText);
        readout(dc, cx, y + r * 0.05, "KCAL", _kcalText);
        readout(dc, cx + r * 0.32, y, "HIGH", _tempText);
        hitCircle(AREA_BATTERY, cx - r * 0.32, y, r * 0.14);
        hitCircle(AREA_CALORIES, cx, y + r * 0.05, r * 0.14);
        hitCircle(AREA_WEATHER, cx + r * 0.32, y, r * 0.14);
    }

    private function readout(dc as Dc, x as Numeric, y as Numeric, label as String, value as String) as Void {
        text(dc, x, y - size * 0.035, _small, label, GREY, CENTER);
        text(dc, x, y + size * 0.02, _label, value, Graphics.COLOR_WHITE, CENTER);
    }
}
