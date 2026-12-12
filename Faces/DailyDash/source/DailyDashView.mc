import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.WatchUi;

//! Face areas that open the matching Garmin glance on touch and hold (see DailyDashDelegate).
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

//! Model name and weekday strip on top, the date, then body battery and a recovery ring on
//! the next line, a centered "hh:mm" between notifications (9 o'clock) and the next sunrise or
//! sunset (3 o'clock), the weather icon with high/low temperatures in one row, dashed steps
//! (left) and projected calories (right) gauges either side of 6 o'clock, and steps, battery and
//! calories along the bottom.
class DailyDashView extends WatchUi.WatchFace {
    // Short gauges along the bezel on either side of 6 o'clock, both filling upwards with solid
    // color bands. Steps on the left, one band per quarter of the goal (red, orange, yellow,
    // green; full at the goal), with the goal just past the top end.
    private const STEPS_START = 264;
    private const STEPS_SPAN = 42;
    private const STEPS_SEGMENTS = 8;
    private const GOAL_ANGLE = 213;
    // Projected calories on the right, a band per KCAL_BAND kcal (green, yellow, red, dark
    // red; full at 4 bands).
    private const KCAL_START = 276;
    private const KCAL_SPAN = 42;
    private const KCAL_SEGMENTS = 8;
    private const KCAL_BAND = 1000;
    private const STRIP_FIRST_ANGLE = 117;
    private const STRIP_STEP = 9;
    private const STEPS_LABEL_ANGLE = 238;
    private const BATTERY_LABEL_ANGLE = 270;
    private const KCAL_LABEL_ANGLE = 302;
    // One dash per hour: the recovery ring fills once per 24 h.
    private const RING_SEGMENTS = 24;

    private const COLOR_WHITE = 0xFFFFFF;
    private const COLOR_LABEL = 0xAAAAAA;
    private const COLOR_CYAN = 0x55FFFF;
    private const COLOR_ACCENT = 0xFF5500;
    private const COLOR_ORANGE = 0xFF8800;
    private const COLOR_RED = 0xFF0000;
    private const COLOR_DARK_RED = 0xAA0000;
    private const COLOR_GREEN = 0x00DD55;
    private const COLOR_YELLOW = 0xFFDD00;
    private const COLOR_COLD = 0x00AAFF;
    private const COLOR_STEPS = 0x00FFFF;
    private const COLOR_MINUTES = 0xC8C8FF;
    // Garmin's Body Battery blue.
    private const COLOR_BODY = 0x3C8CFF;

    private const CENTER = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
    private const LEFT = Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER;

    private var _data as FaceData;
    private var _deviceName as String = "";
    private var _fire as WatchUi.BitmapResource;
    // Read once: on API 4+ every size query resolves the graphics-pool reference again.
    private var _fireWidth as Number;
    private var _fireHeight as Number;
    private var _amoled as Boolean;
    private var _awake as Boolean = true;
    private var _fullFaceShown as Boolean = false;
    private var _lastMinuteOfDay as Number = -1;
    private var _metricsStale as Boolean = true;
    // Offscreen copy of the full face (AMOLED, API 4+), a Graphics.BufferedBitmapReference.
    // Nothing on the face changes within a minute, so the per-second redraws while the
    // screen is on just copy it instead of rendering all the text and arcs again.
    private var _cache as Object? = null;
    private var _cacheValid as Boolean = false;
    private var _width as Number = 0;
    private var _height as Number = 0;

    private var _hourText as String = "";
    private var _minuteText as String = "";
    private var _timeText as String = "";
    private var _goalText as String = "";
    private var _stepsText as String = "";
    private var _kcalText as String = "";
    private var _highText as String = "";
    private var _lowText as String = "";
    private var _recoveryText as String = "";
    private var _batteryText as String = "";
    private var _bodyText as String = "";
    private var _notifyText as String = "";
    private var _sunText as String = "";

    private var _cx as Number = 0;
    private var _cy as Number = 0;
    private var _gaugeRadius as Number = 0;
    // The side gauges share an outer edge along the bezel and thicken from their start
    // (bottom) to their end (top).
    private var _gaugeOuter as Number = 0;
    private var _gaugeThin as Number = 0;
    private var _gaugeThick as Number = 0;
    private var _tickWidth as Number = 0;
    private var _tickOverhang as Number = 0;
    private var _nameRadius as Number = 0;
    private var _stripRadius as Number = 0;
    private var _markerRadius as Number = 0;
    private var _markerSize as Number = 0;
    private var _labelRadius as Number = 0;
    private var _valueRadius as Number = 0;
    // The body battery / recovery row's corners stay inside this radius, clear of the gauges
    // and their ticks.
    private var _rowRadius as Number = 0;
    private var _ringWidth as Number = 0;
    private var _timeX as Number = 0;
    private var _xHour as Number = 0;
    private var _xColon as Number = 0;
    private var _xMinute as Number = 0;
    private var _yDate as Number = 0;
    // Body battery / recovery row: its height and how far each item sits from the center.
    private var _yInfo as Number = 0;
    private var _infoOffset as Number = 0;
    private var _yTime as Number = 0;
    // Notifications at 9 o'clock and the next sunrise/sunset at 3 o'clock: icon over value,
    // centered this far left/right of the center, level with the time.
    private var _sideOffset as Number = 0;
    private var _sideIcon as Number = 0;
    private var _weatherSize as Number = 0;
    private var _yTemps as Number = 0;
    private var _yBottomRow as Number = 0;
    private var _yBatteryRow as Number = 0;
    private var _bottomGap as Number = 0;
    private var _batteryIcon as Number = 0;
    // Touch-and-hold areas. Rectangles (left, top, right, bottom) are measured when their rows
    // are drawn; gauges and the curved bottom labels use bands along the bezel instead.
    private var _dateHit as Array<Number> = [-1, -1, -1, -1] as Array<Number>;
    private var _bodyHit as Array<Number> = [-1, -1, -1, -1] as Array<Number>;
    private var _recoveryHit as Array<Number> = [-1, -1, -1, -1] as Array<Number>;
    private var _batteryHit as Array<Number> = [-1, -1, -1, -1] as Array<Number>;
    private var _tempsHit as Array<Number> = [-1, -1, -1, -1] as Array<Number>;
    private var _stepsHit as Array<Number> = [-1, -1, -1, -1] as Array<Number>;
    private var _kcalHit as Array<Number> = [-1, -1, -1, -1] as Array<Number>;
    private var _notifyHit as Array<Number> = [-1, -1, -1, -1] as Array<Number>;
    private var _sunHit as Array<Number> = [-1, -1, -1, -1] as Array<Number>;
    private var _gaugeMinRadius as Number = 0;
    private var _labelMinRadius as Number = 0;
    private var _stripMinRadius as Number = 0;
    private var _stripMaxRadius as Number = 0;
    private var _aodShift as Number = 0;
    private var _aodDateOffset as Number = 0;
    private var _dim as Number = 0x555555;
    // Unfilled gauge dashes, darker than _dim where the screen has the colors for it.
    private var _dimGauge as Number = 0x555555;

    // Vector fonts where the watch has them (curved labels need them), system fonts otherwise.
    private var _radial as Boolean = false;
    private var _fontName as FontType = Graphics.FONT_XTINY;
    private var _fontStrip as FontType = Graphics.FONT_XTINY;
    private var _fontGoal as FontType = Graphics.FONT_XTINY;
    private var _fontValue as FontType = Graphics.FONT_XTINY;
    private var _fontDate as FontType = Graphics.FONT_XTINY;
    // Body battery / recovery row fonts from largest to smallest; the row uses the first that
    // fits (_rowFont).
    private var _rowFonts as Array<FontType> = [] as Array<FontType>;
    private var _rowFont as FontType = Graphics.FONT_XTINY;
    private var _fontTime as FontType = Graphics.FONT_NUMBER_MEDIUM;
    // Width of the minutes' outline.
    private var _outlineWidth as Number = 2;
    private var _fontSide as FontType = Graphics.FONT_XTINY;
    private var _fontTemps as FontType = Graphics.FONT_XTINY;
    private var _fontAodTime as FontType = Graphics.FONT_NUMBER_MILD;
    private var _fontAodDate as FontType = Graphics.FONT_XTINY;

    function initialize() {
        WatchFace.initialize();
        _data = new FaceData();
        var settings = System.getDeviceSettings();
        _amoled = (settings has :requiresBurnInProtection) && settings.requiresBurnInProtection;
        _fire = WatchUi.loadResource(Rez.Drawables.Fire) as WatchUi.BitmapResource;
        _fireWidth = _fire.getWidth();
        _fireHeight = _fire.getHeight();
        // Apps can only read the part number; the name table is released after the lookup.
        var names = WatchUi.loadResource(Rez.JsonData.DeviceNames) as Dictionary<String, String>;
        var name = names.get(settings.partNumber);
        _deviceName = name != null ? name : "";
    }

    //! Positions are fractions of the screen size, so one layout fits every round screen.
    function onLayout(dc as Dc) as Void {
        var width = dc.getWidth();
        var height = dc.getHeight();
        var size = (width < height ? width : height).toFloat();
        _width = width;
        _height = height;
        _cx = width / 2;
        _cy = height / 2;

        // The gauges' outer edge and middle line (where the step goal sits) are those of a dash
        // of the nominal width; the dashes then thicken from _gaugeThin to _gaugeThick.
        var gaugeWidth = maxOf(4, size * 0.022);
        _gaugeRadius = (size / 2 - maxOf(2, size * 0.016) - gaugeWidth / 2.0).toNumber();
        _gaugeOuter = _gaugeRadius + gaugeWidth / 2;
        _gaugeThin = maxOf(2, size * 0.008);
        _gaugeThick = maxOf(6, size * 0.036);
        _tickWidth = maxOf(2, size * 0.009);
        _tickOverhang = maxOf(2, size * 0.011);
        _nameRadius = (size * 0.458).toNumber();
        _stripRadius = (size * 0.395).toNumber();
        _markerRadius = (size * 0.36).toNumber();
        _markerSize = maxOf(4, size * 0.016);
        _labelRadius = (size * 0.345).toNumber();
        _valueRadius = (size * 0.405).toNumber();
        _ringWidth = maxOf(2, size * 0.008);
        _infoOffset = (size * 0.2).toNumber();
        _aodShift = maxOf(2, size * 0.03);
        _dim = _amoled ? 0x3A3A55 : 0x555555;
        _dimGauge = _amoled ? 0x24242F : 0x555555;

        loadFonts(dc, size);
        // With curved bottom labels the weather row sits well clear of the bottom row; without
        // them the icon rows below need the space.
        _yTemps = (size * (_radial ? 0.735 : 0.765)).toNumber();
        var dateHeight = dc.getFontHeight(_fontDate);
        var tempsHeight = dc.getFontHeight(_fontTemps);
        var valueHeight = dc.getFontHeight(_fontValue);
        // The date sits clear of the weekday strip and its today marker, and the body battery /
        // recovery row clear of the date; the large system fonts of small screens push both down.
        var margin = maxOf(4, size * 0.025);
        var stripBottom = _cy - _stripRadius + dc.getFontHeight(_fontStrip) / 2;
        var markerBottom = _cy - _markerRadius + _markerSize;
        if (markerBottom > stripBottom) {
            stripBottom = markerBottom;
        }
        _yDate = maxOf((size * 0.21).toNumber(), stripBottom + margin + dateHeight * 0.4);
        _yInfo = maxOf((size * 0.295).toNumber(), _yDate + margin + dateHeight * 0.7);
        _rowRadius = _gaugeOuter - _gaugeThick - _tickOverhang - 2;
        // Fallback icon rows under the temperatures: steps and calories, then the battery.
        // Where the battery row would leave the round screen, the block moves up.
        var rowStep = ((tempsHeight + valueHeight) * 0.45).toNumber();
        if (!_radial) {
            var half = size * 0.15;
            var batteryLimit = _cy + Math.sqrt(_cy * _cy - half * half) - valueHeight * 0.4 - 2;
            var lowest = (batteryLimit - valueHeight - rowStep).toNumber();
            if (_yTemps > lowest) {
                _yTemps = lowest;
            }
        }
        _yBottomRow = _yTemps + rowStep;
        _yBatteryRow = _yBottomRow + valueHeight;
        // "hh:mm" is centered between the header rows and the weather row under it: the
        // weather icon in front of "▲high  ▼low".
        var top = (_data.hasBodyBattery || _data.hasRecovery ? _yInfo : _yDate) + dateHeight / 2;
        var bottom = _yTemps - tempsHeight / 2;
        _yTime = (top + bottom) / 2;
        _weatherSize = maxOf(10, tempsHeight * 0.9);
        // The side items hug the bezel at 3 and 9 o'clock; the time gets the width between them.
        var sideHalf = dc.getTextWidthInPixels("00:00", _fontSide) / 2;
        _sideIcon = maxOf(8, size * 0.06);
        _sideOffset = (size / 2 - size * 0.045 - sideHalf).toNumber();
        var timeWidth = 2 * (_sideOffset - sideHalf - size * 0.03);
        // Digits are about 3/4 of a font's ascent, so an ascent of 1.2× the room keeps them
        // within 90 % of it.
        loadTimeFont(dc, size, timeWidth, (bottom - top) * 1.2);
        _outlineWidth = maxOf(2, size * 0.006);
        _timeX = _cx;
        _lastMinuteOfDay = -1;
        _aodDateOffset = (dc.getFontHeight(_fontAodTime) * 0.62).toNumber();
        _bottomGap = (size * 0.06).toNumber();
        _batteryIcon = maxOf(6, size * 0.034);
        // Hold bands: the gauges lie outside the time row, the curved bottom labels start just
        // inside the fire icon (clear of the temperatures), and the weekday strip spans from
        // the today marker to the letters.
        _gaugeMinRadius = (size * 0.43).toNumber();
        _labelMinRadius = _labelRadius - _fireHeight / 2 - (size * 0.01).toNumber();
        _stripMinRadius = _markerRadius - _markerSize - (size * 0.01).toNumber();
        _stripMaxRadius = _stripRadius + dc.getFontHeight(_fontStrip) / 2;
        createCache(_width, _height);
        _metricsStale = true;
    }

    private function loadFonts(dc as Dc, size as Float) as Void {
        var small = [Graphics.FONT_SMALL, Graphics.FONT_TINY, Graphics.FONT_XTINY] as Array<FontDefinition>;
        var tiny = [Graphics.FONT_TINY, Graphics.FONT_XTINY] as Array<FontDefinition>;
        _fontDate = pickFont(dc, small, size * 0.11);
        _fontTemps = pickFont(dc, small, size * 0.10);
        _fontValue = pickFont(dc, tiny, size * 0.095);
        _fontAodDate = pickFont(dc, tiny, size * 0.085);
        _fontAodTime = pickTimeFont(dc,
            [Graphics.FONT_NUMBER_MEDIUM, Graphics.FONT_NUMBER_MILD] as Array<FontDefinition>, size * 0.36, size * 0.6);

        var regular = ["RobotoCondensedRegular", "RobotoRegular"] as Array<String>;
        var bold = ["RobotoCondensedBold", "RobotoMedium"] as Array<String>;
        var name = vectorFont(bold, size * 0.05);
        var strip = vectorFont(regular, size * 0.058);
        var goal = vectorFont(bold, size * 0.05);
        var value = vectorFont(bold, size * 0.07);
        if ((dc has :drawRadialText) && name != null && strip != null && goal != null && value != null) {
            _radial = true;
            _fontName = name;
            _fontStrip = strip;
            _fontGoal = goal;
            _fontValue = value;
        }
        var date = vectorFont(bold, size * 0.075);
        // The body battery / recovery row starts at the date's size and takes a smaller one
        // where it would run into the gauges (small screens).
        _rowFonts = [] as Array<FontType>;
        if (date != null) {
            _fontDate = date;
            _rowFonts.add(date);
            var smaller = vectorFont(bold, size * 0.066);
            if (smaller != null) {
                _rowFonts.add(smaller);
            }
            var smallest = vectorFont(bold, size * 0.058);
            if (smallest != null) {
                _rowFonts.add(smallest);
            }
        } else {
            var first = small.indexOf(_fontDate as FontDefinition);
            for (var i = first < 0 ? 0 : first; i < small.size(); i++) {
                _rowFonts.add(small[i]);
            }
        }
        _rowFont = _fontDate;
        var temps = vectorFont(bold, size * 0.065);
        if (temps != null) {
            _fontTemps = temps;
        }
        _fontSide = _fontValue;
        var side = vectorFont(bold, size * 0.058);
        if (side != null) {
            _fontSide = side;
        }
    }

    //! Largest time font whose "00:00" fits `maxWidth` and whose ascent fits `maxHeight`,
    //! preferring the bold vector faces.
    private function loadTimeFont(dc as Dc, size as Float, maxWidth as Float, maxHeight as Float) as Void {
        var maxAscent = size * 0.3;
        if (maxHeight < maxAscent) {
            maxAscent = maxHeight;
        }
        _fontTime = Graphics.FONT_NUMBER_MILD;
        var fonts = [Graphics.FONT_NUMBER_THAI_HOT, Graphics.FONT_NUMBER_HOT, Graphics.FONT_NUMBER_MEDIUM]
            as Array<FontDefinition>;
        for (var i = 0; i < fonts.size(); i++) {
            if (Graphics.getFontAscent(fonts[i]) <= maxAscent && dc.getTextWidthInPixels("00:00", fonts[i]) <= maxWidth) {
                _fontTime = fonts[i];
                break;
            }
        }
        var faces = ["BionicBold", "BionicSemiBold", "RobotoCondensedBold"] as Array<String>;
        var request = size * 0.4;
        var time = vectorFont(faces, request);
        if (time != null) {
            // Vector fonts scale linearly, so one correction meets both limits.
            var scale = maxAscent / Graphics.getFontAscent(time);
            var width = dc.getTextWidthInPixels("00:00", time);
            if (width * scale > maxWidth) {
                scale = maxWidth / width;
            }
            if (scale < 1.0) {
                time = vectorFont(faces, request * scale);
            }
            if (time != null) {
                _fontTime = time;
            }
        }
    }

    function onShow() as Void {
        _lastMinuteOfDay = -1;
        _metricsStale = true;
        _cacheValid = false;
    }

    function onUpdate(dc as Dc) as Void {
        var clock = System.getClockTime();
        var minuteOfDay = clock.hour * 60 + clock.min;
        if (minuteOfDay != _lastMinuteOfDay) {
            _lastMinuteOfDay = minuteOfDay;
            _data.refreshCalendar(Time.now());
            formatTime(dc, clock, System.getDeviceSettings().is24Hour);
            _metricsStale = true;
        }

        if (_amoled && (!_awake || inLowPowerMode())) {
            _fullFaceShown = false;
            if (!isDisplayOff()) {
                drawAlwaysOn(dc, clock);
            }
            return;
        }

        if (_metricsStale) {
            _metricsStale = false;
            _data.refreshMetrics(clock);
            prepareTexts();
            fitInfoRow(dc);
            _cacheValid = false;
        }

        var face = _cache != null ? cachedFace() : null;
        if (face != null) {
            if (!_cacheValid) {
                drawFace(face.getDc());
                _cacheValid = true;
            }
            dc.drawBitmap(0, 0, face);
        } else {
            drawFace(dc);
        }
        _fullFaceShown = true;
    }

    private function drawFace(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        drawGauges(dc);
        drawHeader(dc);
        drawTime(dc);
        drawSides(dc);
        drawTemps(dc);
        drawBottomLabels(dc);
    }

    // BufferedBitmapReference and the graphics pool exist from API 4.0. AMOLED screens only:
    // they're 16-bit, and anti-aliased text can't be drawn into a palette bitmap.
    (:typecheck(false))
    private function createCache(width as Number, height as Number) as Void {
        _cache = null;
        _cacheValid = false;
        if (_amoled && (Graphics has :createBufferedBitmap)) {
            try {
                _cache = Graphics.createBufferedBitmap({:width => width, :height => height});
            } catch (e) {
                _cache = null;
            }
        }
    }

    //! The offscreen face, or null to draw straight to the screen.
    (:typecheck(false))
    private function cachedFace() as Graphics.BufferedBitmap? {
        var face = _cache.get();
        if (face == null) {
            // The system purged it from the graphics pool; make a new one to redraw.
            createCache(_width, _height);
            face = _cache != null ? _cache.get() : null;
        }
        return face;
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

    // Display modes exist from API 5.0; older AMOLED devices rely on the sleep events alone.
    (:typecheck(false))
    private function inLowPowerMode() as Boolean {
        return (System has :getDisplayMode) && System.getDisplayMode() != System.DISPLAY_MODE_HIGH_POWER;
    }

    (:typecheck(false))
    private function isDisplayOff() as Boolean {
        return (System has :getDisplayMode) && System.getDisplayMode() == System.DISPLAY_MODE_OFF;
    }

    (:typecheck(false))
    private function vectorFont(faces as Array<String>, size as Float) as FontType? {
        if (!(Graphics has :getVectorFont)) {
            return null;
        }
        return Graphics.getVectorFont({:face => faces, :size => size.toNumber()});
    }

    //! Text centered on a circle around the screen center: curved along it where the watch
    //! supports radial text, upright and straight otherwise.
    (:typecheck(false))
    private function ringText(dc as Dc, font as FontType, text as String, angle as Numeric, radius as Numeric,
            clockwise as Boolean, color as Number) as Void {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        if (_radial) {
            dc.drawRadialText(_cx, _cy, font, text, CENTER, angle, radius,
                clockwise ? Graphics.RADIAL_TEXT_DIRECTION_CLOCKWISE : Graphics.RADIAL_TEXT_DIRECTION_COUNTER_CLOCKWISE);
        } else {
            var point = Draw.polar(_cx, _cy, radius, angle);
            dc.drawText(point[0], point[1], font, text, CENTER);
        }
    }

    //! AMOLED always-on: dim time and date only, nudged every minute so no pixel
    //! stays lit (Garmin burn-in rule: <10% luminance, no static pixels).
    private function drawAlwaysOn(dc as Dc, clock as System.ClockTime) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        var phase = clock.min % 4;
        var dx = _aodShift;
        var dy = _aodShift / 2;
        if (phase == 0) {
            dx = -_aodShift;
            dy = -_aodShift / 2;
        } else if (phase == 2) {
            dx = -_aodShift / 2;
            dy = _aodShift;
        } else if (phase == 3) {
            dx = _aodShift / 2;
            dy = -_aodShift;
        }
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_cx + dx, _cy + dy, _fontAodTime, _timeText, CENTER);
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_cx + dx, _cy + dy + _aodDateOffset, _fontAodDate, _data.aodDate, CENTER);
    }

    private function drawGauges(dc as Dc) as Void {
        var goal = _data.stepGoal;
        var steps = goal > 0 ? _data.steps.toFloat() / goal : 0.0;
        if (steps > 1.0) {
            steps = 1.0;
        }
        var circle = [_cx, _cy, _gaugeOuter, _gaugeThin, _gaugeThick] as Array<Number>;
        Draw.bandedArc(dc, circle, STEPS_START, -STEPS_SPAN, STEPS_SEGMENTS, steps,
            [COLOR_RED, COLOR_ORANGE, COLOR_YELLOW, COLOR_GREEN, _dimGauge] as Array<Number>);
        if (steps > 0) {
            gaugeTick(dc, circle, STEPS_START - STEPS_SPAN * steps, steps);
        }
        ringText(dc, _fontGoal, _goalText, GOAL_ANGLE, _gaugeRadius, false, COLOR_CYAN);

        var kcal = _data.calories;
        var burn = kcal != null ? kcal.toFloat() / (KCAL_BAND * 4) : 0.0;
        if (burn > 1.0) {
            burn = 1.0;
        }
        Draw.bandedArc(dc, circle, KCAL_START, KCAL_SPAN, KCAL_SEGMENTS, burn,
            [COLOR_GREEN, COLOR_YELLOW, COLOR_RED, COLOR_DARK_RED, _dimGauge] as Array<Number>);
        if (burn > 0) {
            gaugeTick(dc, circle, KCAL_START + KCAL_SPAN * burn, burn);
        }
    }

    //! White mark across a gauge at `degrees`, `t` of the way along it, overhanging both edges.
    private function gaugeTick(dc as Dc, circle as Array<Number>, degrees as Float, t as Float) as Void {
        var width = Draw.dashWidth(circle, t);
        Draw.tick(dc, _cx, _cy, _gaugeOuter - width / 2, width / 2 + _tickOverhang, degrees, _tickWidth, COLOR_WHITE);
    }

    //! Model name, weekday strip with today marked, the date on its own line, and below it body
    //! battery on the left and the recovery ring on the right.
    private function drawHeader(dc as Dc) as Void {
        // Curved text is the only way the name fits above the strip; skip it on older watches.
        if (_radial && _deviceName.length() > 0) {
            ringText(dc, _fontName, _deviceName, 90, _nameRadius, true, COLOR_ACCENT);
        }
        var initials = _data.weekInitials;
        for (var i = 0; i < initials.size(); i++) {
            var angle = STRIP_FIRST_ANGLE - STRIP_STEP * i;
            var today = i == _data.todayIndex;
            ringText(dc, _fontStrip, initials[i], angle, _stripRadius, true, today ? COLOR_ACCENT : COLOR_LABEL);
            if (today) {
                Draw.outwardTriangle(dc, _cx, _cy, _markerRadius, _markerSize, angle, COLOR_ACCENT);
            }
        }

        var font = _fontDate;
        var height = dc.getFontHeight(font);
        var gap = rowGap(height);
        var reach = height / 2;
        var month = " " + _data.monthShort;
        var x = _cx - dc.getTextWidthInPixels(_data.dayText + month, font) / 2;
        var start = x;
        x = drawText(dc, x, _yDate, font, _data.dayText, COLOR_WHITE);
        x = drawText(dc, x, _yDate, font, month, COLOR_CYAN);
        setRect(_dateHit, start - gap, _yDate - reach, x + gap, _yDate + reach);
        drawInfoRow(dc);
    }

    //! "[body battery] 65" left and "[recovery ring] 5h" right of center, a little below the
    //! date; a watch with only one of them shows it centered.
    private function drawInfoRow(dc as Dc) as Void {
        var body = _data.hasBodyBattery;
        var recovery = _data.hasRecovery;
        var font = _rowFont;
        var height = dc.getFontHeight(font);
        var gap = rowGap(height);
        var reach = height / 2;
        var offset = body && recovery ? _infoOffset : 0;
        if (body) {
            var icon = bodyIconSize(height);
            var bodyX = _cx - offset - bodyWidth(dc, font, height) / 2;
            var bodyStart = bodyX;
            Draw.bodyBatteryIcon(dc, bodyX + icon / 2, _yInfo, icon, COLOR_BODY);
            bodyX = drawText(dc, bodyX + icon + gap / 2, _yInfo, font, _bodyText, COLOR_CYAN);
            setRect(_bodyHit, bodyStart - gap, _yInfo - reach, bodyX + gap, _yInfo + reach);
        }
        if (recovery) {
            var radius = ringRadius(height);
            var ring = 2 * radius + _ringWidth;
            var ringX = _cx + offset - recoveryWidth(dc, font, height) / 2;
            drawRecoveryRing(dc, ringX + ring / 2, _yInfo, radius);
            var end = drawText(dc, ringX + ring + gap / 2, _yInfo, font, _recoveryText, COLOR_CYAN);
            setRect(_recoveryHit, ringX - gap, _yInfo - reach, end + gap, _yInfo + reach);
        }
    }

    //! Picks the largest font for the body battery / recovery row whose outer edges stay inside
    //! `_rowRadius`; its top corners come closest to the gauges. Called when the texts change,
    //! once a minute.
    private function fitInfoRow(dc as Dc) as Void {
        var offset = _data.hasBodyBattery && _data.hasRecovery ? _infoOffset : 0;
        for (var i = 0; i < _rowFonts.size(); i++) {
            _rowFont = _rowFonts[i];
            var height = dc.getFontHeight(_rowFont);
            var reach = 0;
            if (_data.hasBodyBattery) {
                reach = offset + bodyWidth(dc, _rowFont, height) / 2;
            }
            if (_data.hasRecovery) {
                var right = offset + recoveryWidth(dc, _rowFont, height) / 2;
                reach = right > reach ? right : reach;
            }
            var dy = _cy - _yInfo + height / 2;
            var room = _rowRadius * _rowRadius - dy * dy;
            if (room > 0 && reach <= Math.sqrt(room)) {
                return;
            }
        }
    }

    private function bodyWidth(dc as Dc, font as FontType, height as Number) as Number {
        return bodyIconSize(height) + rowGap(height) / 2 + dc.getTextWidthInPixels(_bodyText, font);
    }

    private function recoveryWidth(dc as Dc, font as FontType, height as Number) as Number {
        return 2 * ringRadius(height) + _ringWidth + rowGap(height) / 2 + dc.getTextWidthInPixels(_recoveryText, font);
    }

    private function rowGap(height as Number) as Number {
        return maxOf(4, height * 0.36);
    }

    private function bodyIconSize(height as Number) as Number {
        return maxOf(9, height * 0.7);
    }

    //! The recovery ring is a little shorter than the date text.
    private function ringRadius(height as Number) as Number {
        return maxOf(5, height * 0.42 - _ringWidth / 2.0);
    }

    //! "hh:mm" on one line: white hours and colon, lavender minutes. The x positions are
    //! measured once a minute in formatTime.
    //! Solid white hours and outlined lavender minutes.
    private function drawTime(dc as Dc) as Void {
        dc.setColor(COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_xHour, _yTime, _fontTime, _hourText, LEFT);
        dc.drawText(_xColon, _yTime, _fontTime, ":", LEFT);
        // The minutes in every direction around them, then black in the middle, leave an outline.
        dc.setColor(COLOR_MINUTES, Graphics.COLOR_TRANSPARENT);
        var w = _outlineWidth;
        for (var dx = -w; dx <= w; dx += w) {
            for (var dy = -w; dy <= w; dy += w) {
                if (dx != 0 || dy != 0) {
                    dc.drawText(_xMinute + dx, _yTime + dy, _fontTime, _minuteText, LEFT);
                }
            }
        }
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_xMinute, _yTime, _fontTime, _minuteText, LEFT);
    }

    //! Notifications (Garmin's speech bubble over the count) at 9 o'clock and the next sunrise
    //! or sunset (sun on the horizon over its time) at 3 o'clock, both level with the time.
    private function drawSides(dc as Dc) as Void {
        var height = dc.getFontHeight(_fontSide);
        var gap = _sideIcon / 4;
        var yIcon = _yTime - (height + gap) / 2;
        var yText = yIcon + (_sideIcon + gap + height) / 2;
        var x = _cx - _sideOffset;
        var count = _data.notifications;
        Draw.notificationIcon(dc, x, yIcon, _sideIcon, count > 0 ? COLOR_WHITE : COLOR_LABEL);
        dc.setColor(count > 0 ? COLOR_WHITE : COLOR_LABEL, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, yText, _fontSide, _notifyText, CENTER);
        sideRect(dc, _notifyHit, x, yIcon, yText, _notifyText);

        x = _cx + _sideOffset;
        if (_data.sunEvent == null) {
            setRect(_sunHit, -1, -1, -1, -1);
            return;
        }
        Draw.sunEvent(dc, x, yIcon, _sideIcon, _data.sunEventIsRise, Draw.COLOR_SUN);
        dc.setColor(COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, yText, _fontSide, _sunText, CENTER);
        sideRect(dc, _sunHit, x, yIcon, yText, _sunText);
    }

    private function sideRect(dc as Dc, rect as Array<Number>, x as Number, yIcon as Number, yText as Number,
            text as String) as Void {
        var half = dc.getTextWidthInPixels(text, _fontSide) / 2;
        if (half < _sideIcon / 2) {
            half = _sideIcon / 2;
        }
        half += _sideIcon / 4;
        setRect(rect, x - half, yIcon - _sideIcon * 3 / 4, x + half, yText + dc.getFontHeight(_fontSide) / 2);
    }

    //! Recovery icon in a ring of `radius` centered on (x, y) that fills clockwise once per 24 h
    //! of recovery left: green for the first day, yellow for the second, red beyond, each over a
    //! full ring in the previous day's color.
    private function drawRecoveryRing(dc as Dc, x as Number, y as Number, radius as Number) as Void {
        var cycle = _data.recoveryCycle;
        var color = recoveryColor(cycle);
        var under = cycle > 0 ? recoveryColor(cycle - 1) : _dim;
        if (under == color) {
            // From the fourth day red runs over red, so the full ring underneath is darker.
            under = COLOR_DARK_RED;
        }
        Draw.dashedArc(dc, [x, y, radius + _ringWidth / 2, _ringWidth, _ringWidth] as Array<Number>, 90, -360,
            RING_SEGMENTS, _data.recoveryCycleHours / 24.0, [color, color, under] as Array<Number>);
        Draw.recoveryIcon(dc, x, y, maxOf(6, radius * 1.15), COLOR_WHITE);
    }

    private function recoveryColor(cycle as Number) as Number {
        return cycle == 0 ? COLOR_GREEN : (cycle == 1 ? COLOR_YELLOW : COLOR_RED);
    }

    //! The weather icon in front of "▲high  ▼low", one row centered under the time.
    private function drawTemps(dc as Dc) as Void {
        var font = _fontTemps;
        var height = dc.getFontHeight(font);
        var icon = maxOf(5, height * 0.32);
        var gap = icon / 2;
        var weather = _data.weather;
        var hasIcon = weather != WEATHER_NONE;
        var width = icon + gap + dc.getTextWidthInPixels(_highText, font) + gap * 3
            + icon + gap + dc.getTextWidthInPixels(_lowText, font);
        if (hasIcon) {
            width += _weatherSize + gap * 3;
        }
        var x = _cx - width / 2;
        var start = x;
        if (hasIcon) {
            Draw.weather(dc, x + _weatherSize / 2, _yTemps, _weatherSize, weather, _data.night);
            x += _weatherSize + gap * 3;
        }
        Draw.triangle(dc, x, _yTemps, icon, true, COLOR_ACCENT);
        x = drawText(dc, x + icon + gap, _yTemps, font, _highText, COLOR_WHITE) + gap * 3;
        Draw.triangle(dc, x, _yTemps, icon, false, COLOR_COLD);
        var end = drawText(dc, x + icon + gap, _yTemps, font, _lowText, COLOR_WHITE);
        var reach = (height > _weatherSize ? height : _weatherSize) / 2;
        setRect(_tempsHit, start - gap, _yTemps - reach, end + gap, _yTemps + reach);
    }

    //! "STEPS 6500" under the steps gauge, the battery at 6 o'clock and the fire icon over the
    //! calories on the right, curved along the bezel. Without curved text that doesn't fit, so
    //! compact icon rows sit under the temperatures instead.
    private function drawBottomLabels(dc as Dc) as Void {
        var batteryWidth = Draw.batteryWidth(_batteryIcon);
        if (_radial) {
            var point = Draw.polar(_cx, _cy, _labelRadius, STEPS_LABEL_ANGLE);
            Draw.footprints(dc, point[0].toNumber(), point[1].toNumber(), _fireHeight, COLOR_STEPS);
            ringText(dc, _fontValue, _stepsText, STEPS_LABEL_ANGLE, _valueRadius, false, COLOR_WHITE);
            point = Draw.polar(_cx, _cy, _labelRadius, BATTERY_LABEL_ANGLE);
            drawBattery(dc, point[0].toNumber() - batteryWidth / 2, point[1].toNumber());
            ringText(dc, _fontValue, _batteryText, BATTERY_LABEL_ANGLE, _valueRadius, false, COLOR_WHITE);
            point = Draw.polar(_cx, _cy, _labelRadius, KCAL_LABEL_ANGLE);
            dc.drawBitmap(point[0] - _fireWidth / 2, point[1] - _fireHeight / 2, _fire);
            ringText(dc, _fontValue, _kcalText, KCAL_LABEL_ANGLE, _valueRadius, false, COLOR_WHITE);
            return;
        }
        var font = _fontValue;
        var icon = maxOf(6, dc.getFontHeight(font) * 0.55);
        var gap = icon / 3;
        var stepsWidth = icon + gap + dc.getTextWidthInPixels(_stepsText, font);
        var kcalWidth = _fireWidth + gap + dc.getTextWidthInPixels(_kcalText, font);
        var x = _cx - (stepsWidth + _bottomGap + kcalWidth) / 2;
        var reach = dc.getFontHeight(font) / 2 + gap;
        var start = x;
        Draw.footprints(dc, x + icon / 2, _yBottomRow, icon, COLOR_STEPS);
        x = drawText(dc, x + icon + gap, _yBottomRow, font, _stepsText, COLOR_WHITE);
        setRect(_stepsHit, start - gap, _yBottomRow - reach, x + gap, _yBottomRow + reach);
        x += _bottomGap;
        dc.drawBitmap(x, _yBottomRow - _fireHeight / 2, _fire);
        drawText(dc, x + _fireWidth + gap, _yBottomRow, font, _kcalText, COLOR_WHITE);
        setRect(_kcalHit, x - gap, _yBottomRow - reach, x + kcalWidth + gap, _yBottomRow + reach);

        x = _cx - (batteryWidth + gap * 2 + dc.getTextWidthInPixels(_batteryText, font)) / 2;
        drawBattery(dc, x, _yBatteryRow);
        var end = drawText(dc, x + batteryWidth + gap * 2, _yBatteryRow, font, _batteryText, COLOR_WHITE);
        // Split from the row above halfway between the two.
        setRect(_batteryHit, x - gap, (_yBottomRow + _yBatteryRow) / 2, end + gap, _yBatteryRow + reach);
    }

    //! Battery icon with its left edge at x, vertically centered on y; the fill turns red at 15 %.
    private function drawBattery(dc as Dc, x as Number, y as Number) as Void {
        var level = _data.battery;
        Draw.battery(dc, x, y, _batteryIcon, level, COLOR_WHITE, level <= 15 ? COLOR_RED : COLOR_WHITE);
    }

    //! The face area at (x, y) for the delegate's touch and hold, or AREA_NONE. Only while
    //! the full face is showing, not in always-on. The time and model name have no area.
    function areaAt(x as Number, y as Number) as Number {
        if (!_fullFaceShown) {
            return AREA_NONE;
        }
        if (inRect(_tempsHit, x, y)) {
            return AREA_WEATHER;
        }
        if (inRect(_dateHit, x, y)) {
            return AREA_CALENDAR;
        }
        if (inRect(_bodyHit, x, y)) {
            return AREA_BODY_BATTERY;
        }
        if (inRect(_recoveryHit, x, y)) {
            return AREA_RECOVERY;
        }
        if (inRect(_batteryHit, x, y)) {
            return AREA_BATTERY;
        }
        if (inRect(_stepsHit, x, y)) {
            return AREA_STEPS;
        }
        if (inRect(_kcalHit, x, y)) {
            return AREA_CALORIES;
        }
        if (inRect(_notifyHit, x, y)) {
            return AREA_NOTIFICATIONS;
        }
        if (inRect(_sunHit, x, y)) {
            return _data.sunEventIsRise ? AREA_SUNRISE : AREA_SUNSET;
        }
        // Polar position, counter-clockwise from 3 o'clock like the drawing code.
        var dx = (x - _cx).toFloat();
        var dy = (_cy - y).toFloat();
        var radius = Math.sqrt(dx * dx + dy * dy);
        var angle = Math.toDegrees(Math.atan2(dy, dx));
        if (angle < 0) {
            angle += 360;
        }
        if (radius >= _gaugeMinRadius) {
            // Steps gauge with its goal left of 6 o'clock, calories right of it.
            if (angle >= GOAL_ANGLE - 8 && angle <= STEPS_START + 2) {
                return AREA_STEPS;
            }
            if (angle >= KCAL_START - 2 && angle <= KCAL_START + KCAL_SPAN + 2) {
                return AREA_CALORIES;
            }
        }
        if (_radial && radius >= _labelMinRadius) {
            if (angle >= STEPS_LABEL_ANGLE - 16 && angle <= STEPS_LABEL_ANGLE + 16) {
                return AREA_STEPS;
            }
            if (angle > STEPS_LABEL_ANGLE + 16 && angle < KCAL_LABEL_ANGLE - 16) {
                // The battery at 6 o'clock, between the steps and calories labels.
                return AREA_BATTERY;
            }
            if (angle >= KCAL_LABEL_ANGLE - 16 && angle <= KCAL_LABEL_ANGLE + 16) {
                return AREA_CALORIES;
            }
        }
        var stripEnd = STRIP_FIRST_ANGLE - STRIP_STEP * 6 - STRIP_STEP / 2;
        if (radius >= _stripMinRadius && radius <= _stripMaxRadius
                && angle >= stripEnd && angle <= STRIP_FIRST_ANGLE + STRIP_STEP / 2) {
            return AREA_CALENDAR;
        }
        return AREA_NONE;
    }

    private function inRect(rect as Array<Number>, x as Number, y as Number) as Boolean {
        return x >= rect[0] && x <= rect[2] && y >= rect[1] && y <= rect[3];
    }

    private function setRect(rect as Array<Number>, left as Numeric, top as Numeric, right as Numeric,
            bottom as Numeric) as Void {
        rect[0] = left.toNumber();
        rect[1] = top.toNumber();
        rect[2] = right.toNumber();
        rect[3] = bottom.toNumber();
    }

    //! Draws left-aligned, vertically centered text and returns the x after it.
    private function drawText(dc as Dc, x as Number, y as Number, font as FontType, text as String,
            color as Number) as Number {
        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, text, LEFT);
        return x + dc.getTextWidthInPixels(text, font);
    }

    //! Formats everything that changes with the per-minute data refresh.
    private function prepareTexts() as Void {
        _goalText = formatK(_data.stepGoal);
        _stepsText = _data.steps.format("%d");
        var kcal = _data.calories;
        _kcalText = kcal != null ? kcal.format("%d") : "--";
        _highText = formatTemp(_data.tempHigh);
        _lowText = formatTemp(_data.tempLow);
        var hours = _data.recoveryHours;
        _recoveryText = hours != null ? hours.format("%d") + "h" : "--";
        var days = _data.batteryDays;
        _batteryText = days != null ? days.format("%d") + "d" : _data.battery.format("%d") + "%";
        var body = _data.bodyBattery;
        _bodyText = body != null ? body.format("%d") : "--";
        var count = _data.notifications;
        _notifyText = count > 99 ? "99+" : count.format("%d");
        var sun = _data.sunEvent;
        _sunText = sun != null ? formatClock(sun / 60) : "";
    }

    //! Formats the time and positions its parts so "hh:mm" is centered on the time slot.
    private function formatTime(dc as Dc, clock as System.ClockTime, is24Hour as Boolean) as Void {
        var hour = clock.hour;
        if (!is24Hour) {
            hour = hour % 12;
            if (hour == 0) {
                hour = 12;
            }
        }
        _hourText = hour.format(is24Hour ? "%02d" : "%d");
        _minuteText = clock.min.format("%02d");
        _timeText = _hourText + ":" + _minuteText;
        var hourWidth = dc.getTextWidthInPixels(_hourText, _fontTime);
        var colonWidth = dc.getTextWidthInPixels(":", _fontTime);
        _xHour = _timeX - (hourWidth + colonWidth + dc.getTextWidthInPixels(_minuteText, _fontTime)) / 2;
        _xColon = _xHour + hourWidth;
        _xMinute = _xColon + colonWidth;
    }

    //! "h:mm" or "hh:mm" for a minute of the day, following the 12/24 h setting.
    private function formatClock(minuteOfDay as Number) as String {
        var hour = (minuteOfDay / 60) % 24;
        var is24Hour = System.getDeviceSettings().is24Hour;
        if (!is24Hour) {
            hour = hour % 12;
            if (hour == 0) {
                hour = 12;
            }
        }
        return hour.format(is24Hour ? "%02d" : "%d") + ":" + (minuteOfDay % 60).format("%02d");
    }

    //! 850 -> "850", 6549 -> "6.5K", 10000 -> "10K". Rounds down so a goal never looks reached early.
    private function formatK(value as Number) as String {
        if (value < 1000) {
            return value.format("%d");
        }
        if (value >= 100000) {
            return (value / 1000).format("%d") + "K";
        }
        var tenths = value / 100;
        var whole = (tenths / 10).format("%d");
        return tenths % 10 == 0 ? whole + "K" : whole + "." + (tenths % 10).format("%d") + "K";
    }

    private function formatTemp(value as Number?) as String {
        return value != null ? value.format("%d") + "°" : "--";
    }

    private function pickFont(dc as Dc, fonts as Array<FontDefinition>, maxHeight as Float) as FontDefinition {
        for (var i = 0; i < fonts.size(); i++) {
            if (dc.getFontHeight(fonts[i]) <= maxHeight) {
                return fonts[i];
            }
        }
        return fonts[fonts.size() - 1];
    }

    private function pickTimeFont(dc as Dc, fonts as Array<FontDefinition>, maxHeight as Float,
            maxWidth as Float) as FontDefinition {
        for (var i = 0; i < fonts.size(); i++) {
            if (dc.getFontHeight(fonts[i]) <= maxHeight && dc.getTextWidthInPixels("00:00", fonts[i]) <= maxWidth) {
                return fonts[i];
            }
        }
        return fonts[fonts.size() - 1];
    }

    private function maxOf(minimum as Number, value as Float) as Number {
        var rounded = value.toNumber();
        return rounded > minimum ? rounded : minimum;
    }
}
