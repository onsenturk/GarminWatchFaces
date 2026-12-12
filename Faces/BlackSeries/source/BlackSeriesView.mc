import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

//! Analog performance tachometer around the bezel: silver ticks and numerals in thousands of
//! steps, a red zone past the step goal and a red pointer. The time sits in the middle,
//! battery, body battery and calories in the open bottom of the dial.
class BlackSeriesView extends DashView {
    private const START = 225;
    private const SWEEP = 270;
    private const SILVER = 0xC8C8C8;
    private const GREY = 0x6E6E6E;
    private const RED = 0xE10600;

    private var _time as FontType;
    private var _label as FontType;
    private var _small as FontType;
    private var _c as Array<Number> = [0, 0] as Array<Number>;
    private var _numerals as Array<String> = [] as Array<String>;
    private var _max as Number = 12;
    private var _stepsText as String = "";
    private var _kcalText as String = "";
    private var _bodyText as String = "";
    private var _battText as String = "";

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
        // Thousands of steps up to two past the goal, which starts the red zone.
        var max = data.stepGoal / 1000 + 2;
        if (max < 4) {
            max = 4;
        }
        if (max != _max || _numerals.size() == 0) {
            _max = max;
            _numerals = [] as Array<String>;
            for (var i = 0; i <= max; i++) {
                _numerals.add(i.format("%d"));
            }
        }
        _stepsText = data.steps.format("%d");
        _kcalText = orDash(data.calories);
        _bodyText = orDash(data.bodyBattery);
        _battText = batteryText();
    }

    function drawFace(dc as Dc) as Void {
        var r = size / 2;
        var goal = data.stepGoal > 0 ? data.stepGoal.toFloat() / (_max * 1000) : 1.0;
        Gauge.band(dc, _c, r * 0.83, px(0.014), START, SWEEP, goal, 1.0, RED);
        Gauge.ticks(dc, _c, r * 0.9, r * 0.97, START, SWEEP, _max * 4 + 1, 2, GREY);
        Gauge.ticks(dc, _c, r * 0.86, r * 0.97, START, SWEEP, _max + 1, 4, SILVER);
        Gauge.numerals(dc, _c, r * 0.73, START, SWEEP, _numerals, _small, SILVER);
        text(dc, cx, cy - r * 0.47, _small, "×1000", GREY, CENTER);

        var f = clamp01(data.steps.toFloat() / (_max * 1000));
        Gauge.needle(dc, _c, Gauge.angle(START, SWEEP, f), r * 0.56, r * 0.97, px(0.024), RED);
        hit(AREA_STEPS, 0, 0, size, cy - r * 0.2);

        text(dc, cx, cy - r * 0.3, fontFor(dayText, _label, Graphics.FONT_XTINY), dayText + " " + monthText,
            SILVER, CENTER);
        text(dc, cx, cy, _time, timeText, Graphics.COLOR_WHITE, CENTER);
        text(dc, cx, cy + r * 0.22, _small, "STEPS", GREY, CENTER);
        text(dc, cx, cy + r * 0.33, _label, _stepsText, Graphics.COLOR_WHITE, CENTER);

        var y = cy + r * 0.68;
        var x = r * 0.25;
        readout(dc, cx - x, y, "BATT", _battText);
        readout(dc, cx, y + r * 0.23, "BODY", _bodyText);
        readout(dc, cx + x, y, "KCAL", _kcalText);
        hitCircle(AREA_BATTERY, cx - x, y, r * 0.12);
        hitCircle(AREA_BODY_BATTERY, cx, y + r * 0.23, r * 0.1);
        hitCircle(AREA_CALORIES, cx + x, y, r * 0.12);
    }

    private function readout(dc as Dc, x as Numeric, y as Numeric, label as String, value as String) as Void {
        text(dc, x, y - size * 0.03, _small, label, GREY, CENTER);
        text(dc, x, y + size * 0.015, _label, value, Graphics.COLOR_WHITE, CENTER);
    }
}
