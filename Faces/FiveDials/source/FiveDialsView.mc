import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

//! Five round instruments, the classic sports-car arrangement: a large tachometer for steps
//! in the middle, fuel-style battery and body battery dials either side, calories and a date
//! dial below them, and the time above.
class FiveDialsView extends DashView {
    private const START = 225;
    private const SWEEP = 270;
    private const NEEDLE = 0xFF5A00;
    private const GREY = 0x8C8C8C;
    private const FACE = 0x0E0E0E;
    private const RIM = 0x4A4A4A;
    private const KCAL_FULL = 4000.0;

    private var _time as FontType;
    private var _label as FontType;
    private var _small as FontType;
    private var _numerals as Array<String> = [] as Array<String>;
    private var _max as Number = 12;
    private var _battText as String = "";
    private var _bodyText as String = "";
    private var _kcalText as String = "";
    private var _dayNumber as String = "";

    function initialize() {
        DashView.initialize();
        _time = WatchUi.loadResource(Rez.Fonts.Time) as FontType;
        _label = WatchUi.loadResource(Rez.Fonts.Label) as FontType;
        _small = WatchUi.loadResource(Rez.Fonts.Small) as FontType;
    }

    function prepare() as Void {
        var max = data.stepGoal / 1000 + 2;
        max += max % 2;
        if (max < 4) {
            max = 4;
        }
        if (max != _max || _numerals.size() == 0) {
            _max = max;
            _numerals = [] as Array<String>;
            for (var i = 0; i <= max; i += 2) {
                _numerals.add(i.format("%d"));
            }
        }
        _battText = data.battery.format("%d") + "%";
        _bodyText = orDash(data.bodyBattery);
        _kcalText = orDash(data.calories);
        _dayNumber = data.dayText;
    }

    function drawFace(dc as Dc) as Void {
        var r = size / 2;
        text(dc, cx, cy - r * 0.62, _time, timeText, Graphics.COLOR_WHITE, CENTER);

        var ccy = cy + r * 0.12;
        // Center tachometer.
        var big = r * 0.4;
        var c = face(dc, cx, ccy, big);
        Gauge.band(dc, c, big * 0.9, px(0.01), START, SWEEP, data.stepGoal.toFloat() / (_max * 1000), 1.0, 0xC00000);
        Gauge.ticks(dc, c, big * 0.86, big * 0.96, START, SWEEP, _max * 2 + 1, 2, GREY);
        Gauge.ticks(dc, c, big * 0.8, big * 0.96, START, SWEEP, _max / 2 + 1, 3, Graphics.COLOR_WHITE);
        Gauge.numerals(dc, c, big * 0.64, START, SWEEP, _numerals, _small, Graphics.COLOR_WHITE);
        text(dc, cx, ccy + big * 0.34, _small, "×1000", GREY, CENTER);
        text(dc, cx, ccy + big * 0.56, _small, "STEPS", GREY, CENTER);
        hand(dc, c, clamp01(data.steps.toFloat() / (_max * 1000)), big);
        hitCircle(AREA_STEPS, cx, ccy, big);

        var side = r * 0.24;
        var body = data.bodyBattery;
        small(dc, cx - r * 0.66, ccy, side, data.battery / 100.0, ["E", "F"] as Array<String>, "BATT", _battText);
        small(dc, cx + r * 0.66, ccy, side, body != null ? body / 100.0 : 0.0, ["0", "100"] as Array<String>, "BODY",
            _bodyText);
        hitCircle(AREA_BATTERY, cx - r * 0.66, ccy, side);
        hitCircle(AREA_BODY_BATTERY, cx + r * 0.66, ccy, side);

        var low = r * 0.2;
        var lx = r * 0.467;
        var ly = ccy + r * 0.467;
        var kcal = data.calories;
        small(dc, cx - lx, ly, low, kcal != null ? clamp01(kcal / KCAL_FULL) : 0.0, ["0", "4"] as Array<String>, "KCAL",
            _kcalText);
        hitCircle(AREA_CALORIES, cx - lx, ly, low);

        // Date dial.
        face(dc, cx + lx, ly, low);
        var weekday = fontFor(dayText, _small, Graphics.FONT_XTINY);
        text(dc, cx + lx, ly - low * 0.48, weekday, dayText.substring(0, dayText.find(" ")) as String, GREY, CENTER);
        text(dc, cx + lx, ly + low * 0.02, _label, _dayNumber, Graphics.COLOR_WHITE, CENTER);
        text(dc, cx + lx, ly + low * 0.5, fontFor(monthText, _small, Graphics.FONT_XTINY), monthText, NEEDLE, CENTER);
        hitCircle(AREA_CALENDAR, cx + lx, ly, low);
    }

    //! Dark dial face with its rim; returns its center.
    private function face(dc as Dc, x as Numeric, y as Numeric, radius as Float) as Array<Number> {
        dc.setColor(FACE, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x, y, radius);
        var c = [x.toNumber(), y.toNumber()] as Array<Number>;
        Gauge.ring(dc, c, radius, 2, RIM);
        return c;
    }

    private function hand(dc as Dc, c as Array<Number>, fraction as Float, radius as Float) as Void {
        var a = Gauge.angle(START, SWEEP, fraction);
        Gauge.needle(dc, c, a, -radius * 0.12, radius * 0.88, radius * 0.08, NEEDLE);
        dc.setColor(0x2A2A2A, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(c[0], c[1], radius * 0.09);
        dc.setColor(NEEDLE, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(c[0], c[1], radius * 0.035);
    }

    private function small(dc as Dc, x as Numeric, y as Numeric, radius as Float, fraction as Float,
            ends as Array<String>, label as String, value as String) as Void {
        var c = face(dc, x, y, radius);
        Gauge.ticks(dc, c, radius * 0.78, radius * 0.94, START, SWEEP, 9, 2, Graphics.COLOR_WHITE);
        Gauge.numerals(dc, c, radius * 0.62, START, SWEEP, ends, _small, GREY);
        text(dc, x, y - radius * 0.38, _small, label, GREY, CENTER);
        text(dc, x, y + radius * 0.74, _small, value, Graphics.COLOR_WHITE, CENTER);
        hand(dc, c, clamp01(fraction), radius);
    }
}
