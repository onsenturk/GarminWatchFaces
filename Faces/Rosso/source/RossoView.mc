import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

//! Rosso: a yellow tachometer dial with black numerals in thousands of steps, a red zone past
//! the goal, a red needle and the time in its open lower half. The black rim carries the
//! date, battery, calories and the step count.
class RossoView extends DashView {
    private const START = 225;
    private const SWEEP = 270;
    private const YELLOW = 0xFFD200;
    private const RED = 0xE00000;
    private const GREY = 0x9A9A9A;

    private var _time as FontType;
    private var _label as FontType;
    private var _small as FontType;
    private var _c as Array<Number> = [0, 0] as Array<Number>;
    private var _numerals as Array<String> = [] as Array<String>;
    private var _max as Number = 12;
    private var _stepsText as String = "";
    private var _kcalText as String = "";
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
        _battText = batteryText();
    }

    function drawFace(dc as Dc) as Void {
        var r = size / 2;
        var dial = r * 0.7;
        dc.setColor(YELLOW, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, dial);
        var goal = data.stepGoal > 0 ? data.stepGoal.toFloat() / (_max * 1000) : 1.0;
        Gauge.band(dc, _c, dial * 0.95, px(0.022), START, SWEEP, goal, 1.0, RED);
        Gauge.ticks(dc, _c, dial * 0.9, dial * 0.99, START, SWEEP, _max * 4 + 1, 2, Graphics.COLOR_BLACK);
        Gauge.ticks(dc, _c, dial * 0.82, dial * 0.99, START, SWEEP, _max + 1, 4, Graphics.COLOR_BLACK);
        Gauge.numerals(dc, _c, dial * 0.68, START, SWEEP, _numerals, _small, Graphics.COLOR_BLACK);
        text(dc, cx, cy - dial * 0.34, _small, "×1000", 0x5A4A00, CENTER);
        text(dc, cx, cy + dial * 0.64, _time, timeText, Graphics.COLOR_BLACK, CENTER);

        var a = Gauge.angle(START, SWEEP, clamp01(data.steps.toFloat() / (_max * 1000)));
        Gauge.needle(dc, _c, a, -dial * 0.14, dial * 0.96, dial * 0.07, RED);
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, dial * 0.08);
        dc.setColor(RED, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(cx, cy, dial * 0.03);
        hitCircle(AREA_STEPS, cx, cy - dial * 0.3, dial * 0.6);

        var date = dayText + " " + monthText;
        text(dc, cx, cy - r * 0.87, fontFor(date, _label, Graphics.FONT_XTINY), date, Graphics.COLOR_WHITE, CENTER);
        hit(AREA_CALENDAR, cx - r * 0.35, cy - r, cx + r * 0.35, cy - r * 0.76);
        rim(dc, cx - r * 0.87, cy - r * 0.06, "BATT", _battText);
        hitCircle(AREA_BATTERY, cx - r * 0.87, cy, r * 0.12);
        rim(dc, cx + r * 0.87, cy - r * 0.06, "KCAL", _kcalText);
        hitCircle(AREA_CALORIES, cx + r * 0.87, cy, r * 0.12);
        text(dc, cx, cy + r * 0.84, _label, _stepsText, Graphics.COLOR_WHITE, CENTER);
        text(dc, cx, cy + r * 0.93, _small, "STEPS", GREY, CENTER);
    }

    private function rim(dc as Dc, x as Numeric, y as Numeric, label as String, value as String) as Void {
        text(dc, x, y, _small, label, GREY, CENTER);
        text(dc, x, y + size * 0.055, _small, value, Graphics.COLOR_WHITE, CENTER);
    }
}
