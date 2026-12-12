import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

//! Hexa: an angular segment tachometer around the bezel that fills amber with steps, then
//! orange and red near the goal; the time in a hexagon frame, and three hexagon tiles for
//! battery, calories and body battery.
class HexaView extends DashView {
    private const SEGMENTS = 23;
    private const AMBER = 0xFFB400;
    private const GREY = 0x8A8A8A;
    private const TILE = 0x161616;

    private var _time as FontType;
    private var _label as FontType;
    private var _small as FontType;
    private var _c as Array<Number> = [0, 0] as Array<Number>;
    private var _colors as Array<Number> = [] as Array<Number>;
    private var _stepsText as String = "";
    private var _kcalText as String = "";
    private var _bodyText as String = "";
    private var _battText as String = "";

    function initialize() {
        DashView.initialize();
        _time = WatchUi.loadResource(Rez.Fonts.Time) as FontType;
        _label = WatchUi.loadResource(Rez.Fonts.Label) as FontType;
        _small = WatchUi.loadResource(Rez.Fonts.Small) as FontType;
        for (var i = 0; i < SEGMENTS; i++) {
            _colors.add(i < 17 ? AMBER : (i < 21 ? 0xFF6A00 : 0xFF1E1E));
        }
        _colors.add(0x2A2A2A);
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
        Gauge.segments(dc, _c, r * 0.84, r * 0.97, 205, 230, SEGMENTS, lit, _colors);

        var hy = cy - r * 0.1;
        Gauge.hexagon(dc, cx, hy, r * 0.64, false, false, px(0.008), AMBER);
        var date = dayText + " " + monthText;
        text(dc, cx, hy - r * 0.3, fontFor(date, _small, Graphics.FONT_XTINY), date, AMBER, CENTER);
        hit(AREA_CALENDAR, cx - r * 0.3, hy - r * 0.4, cx + r * 0.3, hy - r * 0.2);
        text(dc, cx, hy, _time, timeText, Graphics.COLOR_WHITE, CENTER);
        text(dc, cx, hy + r * 0.24, _label, _stepsText, Graphics.COLOR_WHITE, CENTER);
        text(dc, cx, hy + r * 0.36, _small, "STEPS", GREY, CENTER);
        hit(AREA_STEPS, cx - r * 0.3, hy + r * 0.15, cx + r * 0.3, hy + r * 0.44);

        var y = cy + r * 0.7;
        tile(dc, cx - r * 0.42, y, "BATT", _battText);
        tile(dc, cx, y + r * 0.08, "KCAL", _kcalText);
        tile(dc, cx + r * 0.42, y, "BODY", _bodyText);
        hitCircle(AREA_BATTERY, cx - r * 0.42, y, r * 0.17);
        hitCircle(AREA_CALORIES, cx, y + r * 0.08, r * 0.17);
        hitCircle(AREA_BODY_BATTERY, cx + r * 0.42, y, r * 0.17);
    }

    private function tile(dc as Dc, x as Numeric, y as Numeric, label as String, value as String) as Void {
        var radius = size * 0.085;
        Gauge.hexagon(dc, x, y, radius, true, true, 1, TILE);
        Gauge.hexagon(dc, x, y, radius, true, false, 2, AMBER);
        text(dc, x, y - radius * 0.36, _small, label, AMBER, CENTER);
        text(dc, x, y + radius * 0.24, _label, value, Graphics.COLOR_WHITE, CENTER);
    }
}
