import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

//! Face areas that open the matching Garmin glance on touch and hold (see DashDelegate).
enum {
    AREA_NONE,
    AREA_STEPS,
    AREA_CALORIES,
    AREA_BATTERY,
    AREA_BODY_BATTERY,
    AREA_RECOVERY,
    AREA_WEATHER,
    AREA_CALENDAR,
    AREA_NOTIFICATIONS,
    AREA_SUNRISE,
    AREA_SUNSET
}

//! Base for the dashboard faces: reads the data once a minute, keeps a rendered copy of the
//! face on AMOLED watches (API 4+) so the per-second redraws only copy it, shows a dim moving
//! time and date in always-on mode, and maps touch-and-hold points to glances.
//! Faces override layoutFace, prepare and drawFace, and register hold areas with hit().
class DashView extends WatchUi.WatchFace {
    const CENTER = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    const LEFT = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;
    const RIGHT = Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER;

    protected var data as FaceData;
    protected var amoled as Boolean;
    protected var size as Float = 0.0;
    protected var cx as Number = 0;
    protected var cy as Number = 0;
    protected var hourText as String = "";
    protected var minuteText as String = "";
    protected var timeText as String = "";
    // "SUN 22" style day and the localized short month, in the watch's language.
    protected var dayText as String = "";
    protected var monthText as String = "";

    private var _awake as Boolean = true;
    private var _lastMinute as Number = -1;
    private var _metricsStale as Boolean = true;
    private var _cache as Object? = null;
    private var _cacheValid as Boolean = false;
    private var _width as Number = 0;
    private var _height as Number = 0;
    private var _hits as Array<Array<Number>> = [] as Array<Array<Number>>;
    private var _fontAodTime as FontType = Graphics.FONT_NUMBER_MILD;
    private var _fontAodDate as FontType = Graphics.FONT_XTINY;
    private var _aodShift as Number = 2;
    private var _aodDateOffset as Number = 0;

    function initialize() {
        WatchFace.initialize();
        data = new FaceData();
        var settings = System.getDeviceSettings();
        amoled = (settings has :requiresBurnInProtection) && settings.requiresBurnInProtection;
    }

    function onLayout(dc as Dc) as Void {
        _width = dc.getWidth();
        _height = dc.getHeight();
        size = (_width < _height ? _width : _height).toFloat();
        cx = _width / 2;
        cy = _height / 2;
        _fontAodTime = dc.getFontHeight(Graphics.FONT_NUMBER_MEDIUM) <= size * 0.36
            ? Graphics.FONT_NUMBER_MEDIUM : Graphics.FONT_NUMBER_MILD;
        _fontAodDate = dc.getFontHeight(Graphics.FONT_TINY) <= size * 0.085 ? Graphics.FONT_TINY : Graphics.FONT_XTINY;
        _aodDateOffset = (dc.getFontHeight(_fontAodTime) * 0.62).toNumber();
        _aodShift = px(0.03);
        layoutFace(dc);
        createCache();
        _metricsStale = true;
    }

    //! Called once the screen size is known.
    function layoutFace(dc as Dc) as Void {
    }

    //! Called after each per-minute data refresh, to format texts.
    function prepare() as Void {
    }

    //! Draws the full face; register hold areas with hit().
    function drawFace(dc as Dc) as Void {
    }

    function onShow() as Void {
        _lastMinute = -1;
        _metricsStale = true;
        _cacheValid = false;
    }

    function onUpdate(dc as Dc) as Void {
        var clock = System.getClockTime();
        var minute = clock.hour * 60 + clock.min;
        if (minute != _lastMinute) {
            _lastMinute = minute;
            var now = Time.now();
            data.refreshCalendar(now);
            formatTime(clock);
            dayText = data.aodDate;
            monthText = data.monthShort;
            _metricsStale = true;
        }
        if (amoled && (!_awake || inLowPowerMode())) {
            if (!isDisplayOff()) {
                drawAlwaysOn(dc, clock);
            }
            return;
        }
        if (_metricsStale) {
            _metricsStale = false;
            data.refreshMetrics(clock);
            Demo.apply(data);
            prepare();
            _cacheValid = false;
        }
        var face = _cache != null ? cachedFace() : null;
        if (face != null) {
            if (!_cacheValid) {
                render(face.getDc());
                _cacheValid = true;
            }
            dc.drawBitmap(0, 0, face);
        } else {
            render(dc);
        }
        drawOverlay(dc, clock, _awake);
    }

    //! Draws over the (cached) face on every update, e.g. things that change each second.
    function drawOverlay(dc as Dc, clock as System.ClockTime, awake as Boolean) as Void {
    }

    private function render(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        _hits = [] as Array<Array<Number>>;
        drawFace(dc);
    }

    function onEnterSleep() as Void {
        _awake = false;
        WatchUi.requestUpdate();
    }

    function onExitSleep() as Void {
        _awake = true;
        _metricsStale = true;
        WatchUi.requestUpdate();
    }

    //! The topmost hold area containing (x, y), or AREA_NONE.
    function areaAt(x as Number, y as Number) as Number {
        for (var i = _hits.size() - 1; i >= 0; i--) {
            var h = _hits[i];
            if (x >= h[1] && x <= h[3] && y >= h[2] && y <= h[4]) {
                return h[0];
            }
        }
        return AREA_NONE;
    }

    protected function hit(area as Number, left as Numeric, top as Numeric, right as Numeric, bottom as Numeric) as Void {
        _hits.add([area, left.toNumber(), top.toNumber(), right.toNumber(), bottom.toNumber()] as Array<Number>);
    }

    //! Hold area of `radius` around (x, y).
    protected function hitCircle(area as Number, x as Numeric, y as Numeric, radius as Numeric) as Void {
        hit(area, x - radius, y - radius, x + radius, y + radius);
    }

    //! `fraction` of the screen size in pixels.
    protected function px(fraction as Float) as Number {
        return (size * fraction + 0.5).toNumber();
    }

    protected function text(dc as Dc, x as Numeric, y as Numeric, font as FontType, value as String, color as Number,
            justify as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, value, justify);
    }

    //! `custom` where every character of `value` is in the bitmap fonts (Latin-1), else `fallback`.
    protected function fontFor(value as String, custom as FontType, fallback as FontType) as FontType {
        var chars = value.toCharArray();
        for (var i = 0; i < chars.size(); i++) {
            if (chars[i].toNumber() > 0xFF) {
                return fallback;
            }
        }
        return custom;
    }

    //! Steps as a fraction of the goal, 0-`max`.
    protected function stepsFraction(max as Float) as Float {
        var goal = data.stepGoal;
        var f = goal > 0 ? data.steps.toFloat() / goal : 0.0;
        return f > max ? max : f;
    }

    protected function clamp01(value as Float) as Float {
        return value < 0.0 ? 0.0 : (value > 1.0 ? 1.0 : value);
    }

    protected function batteryText() as String {
        var days = data.batteryDays;
        return days != null ? days.format("%d") + "D" : data.battery.format("%d") + "%";
    }

    protected function tempText(value as Number?) as String {
        return value != null ? value.format("%d") + "°" : "--";
    }

    protected function orDash(value as Number?) as String {
        return value != null ? value.format("%d") : "--";
    }

    private function formatTime(clock as System.ClockTime) as Void {
        var is24Hour = System.getDeviceSettings().is24Hour;
        var hour = clock.hour;
        if (!is24Hour) {
            hour = hour % 12;
            if (hour == 0) {
                hour = 12;
            }
        }
        hourText = hour.format(is24Hour ? "%02d" : "%d");
        minuteText = clock.min.format("%02d");
        timeText = hourText + ":" + minuteText;
    }

    //! AMOLED always-on: dim time and date only, nudged every minute so no pixel stays lit.
    //! Faces may override it; keep it under Garmin's 10 % lit-pixel limit and use aodOffset.
    function drawAlwaysOn(dc as Dc, clock as System.ClockTime) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        var offset = aodOffset(clock);
        var dx = offset[0];
        var dy = offset[1];
        text(dc, cx + dx, cy + dy, _fontAodTime, timeText, Graphics.COLOR_LT_GRAY, CENTER);
        text(dc, cx + dx, cy + dy + _aodDateOffset, _fontAodDate, data.aodDate, Graphics.COLOR_DK_GRAY, CENTER);
    }

    //! The always-on burn-in shift for this minute, [dx, dy] in pixels.
    protected function aodOffset(clock as System.ClockTime) as Array<Number> {
        var phase = clock.min % 4;
        var dx = phase < 2 ? _aodShift : -_aodShift;
        var dy = phase % 2 == 0 ? _aodShift / 2 : -_aodShift / 2;
        return [dx, dy] as Array<Number>;
    }

    (:typecheck(false))
    private function createCache() as Void {
        _cache = null;
        _cacheValid = false;
        if (amoled && (Graphics has :createBufferedBitmap)) {
            try {
                _cache = Graphics.createBufferedBitmap({:width => _width, :height => _height});
            } catch (e) {
                _cache = null;
            }
        }
    }

    (:typecheck(false))
    private function cachedFace() as Graphics.BufferedBitmap? {
        var face = _cache.get();
        if (face == null) {
            createCache();
            face = _cache != null ? _cache.get() : null;
        }
        return face;
    }

    (:typecheck(false))
    private function inLowPowerMode() as Boolean {
        return (System has :getDisplayMode) && System.getDisplayMode() != System.DISPLAY_MODE_HIGH_POWER;
    }

    (:typecheck(false))
    private function isDisplayOff() as Boolean {
        return (System has :getDisplayMode) && System.getDisplayMode() == System.DISPLAY_MODE_OFF;
    }
}
