import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

//! Terminal: the face as a shell session. `date` prints the time with a blinking cursor and
//! the date with its ISO week; `status --today` lists steps (of the goal), battery and body
//! battery as ASCII bars, then calories, today's high/low, notifications and the next sunrise
//! or sunset. Always-on shows hollow digits under `$ sleep --until=wrist`.
class TerminalView extends DashView {
    private const USER = "user";
    private const HOST = "garmin";
    private const BAR = 10;
    // The waking day the step goal is paced over: 7:00 to 22:00.
    private const WAKE_START_MIN = 7 * 60;
    private const WAKE_END_MIN = 22 * 60;
    private const GREEN = 0x39FF7A;
    private const BLUE = 0x5AA0FF;
    private const WHITE = 0xE8E8E8;
    private const DIM = 0x5F7466;
    private const AMBER = 0xFFB000;
    private const YELLOW = 0xFFE03A;
    private const RED = 0xFF5555;
    private const SCANLINE = 0x0B140E;
    private const AOD_DIGITS = 0x2F8A4F;

    private var _time as FontType;
    private var _aodTime as FontType;
    private var _text as FontType;
    private var _small as FontType;
    // Layout positions are pixels of the 454 px design, scaled by this (see dp).
    private var _scale as Float = 1.0;
    private var _dateKey as Number = -1;
    // The words around the numbers, and the date; TerminalCNView replaces them with Chinese.
    // A status label is 6 columns wide so the bars line up.
    protected var stepsLabel as String = "steps ";
    protected var batteryLabel as String = "batt  ";
    protected var bodyLabel as String = "body  ";
    protected var caloriesLabel as String = "kcal ";
    protected var weatherLabel as String = "  wx ";
    protected var messagesLabel as String = "msg ";
    protected var sunriseLabel as String = "  sun ";
    protected var sunsetLabel as String = "  sun ";
    // "Sun 06 Dec 2026", its short form for always-on, and " wk49" after the full date.
    protected var fullDate as String = "";
    protected var shortDate as String = "";
    protected var weekLabel as String = "";
    // True where the bitmap font has every character of the date; otherwise a date with
    // characters outside Latin-1 is drawn in the watch's own font.
    protected var dateInOwnFont as Boolean = false;
    private var _steps as Array<String or Number> = [] as Array<String or Number>;
    private var _batt as Array<String or Number> = [] as Array<String or Number>;
    private var _body as Array<String or Number> = [] as Array<String or Number>;
    private var _kcal as Array<String or Number> = [] as Array<String or Number>;
    private var _wx as Array<String or Number> = [] as Array<String or Number>;
    private var _msg as Array<String or Number> = [] as Array<String or Number>;
    private var _sun as Array<String or Number> = [] as Array<String or Number>;
    // Where drawFace put the blinking cursors: the "_" after the time and the prompt's block.
    private var _timeCursor as Array<Numeric> = [0, 0] as Array<Numeric>;
    private var _promptCursor as Array<Numeric> = [0, 0] as Array<Numeric>;

    function initialize() {
        DashView.initialize();
        _time = WatchUi.loadResource(Rez.Fonts.Time) as FontType;
        _aodTime = WatchUi.loadResource(Rez.Fonts.AodTime) as FontType;
        _text = WatchUi.loadResource(Rez.Fonts.Text) as FontType;
        _small = WatchUi.loadResource(Rez.Fonts.Small) as FontType;
    }

    function layoutFace(dc as Dc) as Void {
        _scale = size / 454.0;
    }

    function prepare() as Void {
        refreshDate();

        var goal = data.stepGoal;
        _steps = [stepsLabel, DIM, bar(stepsFraction(1.0)), stepsColor(),
            " " + pad(data.steps.format("%d"), 5), WHITE] as Array<String or Number>;
        if (goal > 0) {
            _steps.addAll(["/" + goal.format("%d"), DIM] as Array<String or Number>);
        }

        var battery = data.battery;
        _batt = [batteryLabel, DIM, bar(battery / 100.0), batteryColor(),
            " " + pad(battery.format("%d") + "%", 5), WHITE] as Array<String or Number>;
        var days = data.batteryDays;
        if (days != null) {
            _batt.addAll([" " + days.format("%d") + "d", DIM] as Array<String or Number>);
        }

        var body = data.bodyBattery;
        _body = [bodyLabel, DIM, bar(body != null ? body / 100.0 : 0.0), body != null ? levelColor(body, 30, 60) : DIM,
            " " + pad(orDash(body), 5), WHITE] as Array<String or Number>;

        var high = data.tempHigh;
        var low = data.tempLow;
        var temps = high == null && low == null ? "--" : tempText(high) + "/" + tempText(low);
        _kcal = [caloriesLabel, DIM, orDash(data.calories), WHITE] as Array<String or Number>;
        _wx = [weatherLabel, DIM, temps, WHITE] as Array<String or Number>;

        var count = data.notifications;
        _msg = [messagesLabel, DIM, count.format("%d"), count > 0 ? AMBER : WHITE] as Array<String or Number>;
        _sun = [data.sunEventIsRise ? sunriseLabel : sunsetLabel, DIM,
            (data.sunEventIsRise ? "↑" : "↓") + clockText(data.sunEvent), WHITE] as Array<String or Number>;
    }

    function drawFace(dc as Dc) as Void {
        dc.setColor(SCANLINE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        var bottom = size.toNumber();
        for (var y = 0; y < bottom; y += 4) {
            dc.drawLine(0, y, bottom, y);
        }

        text(dc, cx, dp(52), _small, "── tty1 ─ " + HOST + " ──", DIM, CENTER);
        spans(dc, dp(52), dp(91), _text,
            [USER + "@" + HOST, GREEN, ":", WHITE, "~", BLUE, "$ date", WHITE] as Array<String or Number>);

        var timeWidth = dc.getTextWidthInPixels(timeText, _time);
        var left = cx - (timeWidth + dc.getTextWidthInPixels("_", _time)) / 2;
        text(dc, left, dp(152), _time, timeText, GREEN, LEFT);
        _timeCursor = [left + timeWidth, dp(152)] as Array<Numeric>;

        var x = dp(52);
        var y = dp(216.5);
        var dateFont = dateFontFor(fullDate);
        text(dc, x, y, dateFont, fullDate, WHITE, LEFT);
        var end = x + dc.getTextWidthInPixels(fullDate, dateFont);
        text(dc, end, y, _text, weekLabel, DIM, LEFT);
        end += dc.getTextWidthInPixels(weekLabel, _text);
        hit(AREA_CALENDAR, x, y - dp(14), end, y + dp(14));

        spans(dc, dp(34), dp(254.5), _text, ["$", GREEN, " status --today", WHITE] as Array<String or Number>);
        row(dc, dp(284.5), _steps, AREA_STEPS);
        row(dc, dp(308.5), _batt, AREA_BATTERY);
        row(dc, dp(332.5), _body, AREA_BODY_BATTERY);
        pair(dc, dp(362.5), _kcal, AREA_CALORIES, _wx, AREA_WEATHER);
        pair(dc, dp(388.5), _msg, AREA_NOTIFICATIONS, _sun, data.sunEventIsRise ? AREA_SUNRISE : AREA_SUNSET);

        var prompt = "$ ";
        var promptWidth = dc.getTextWidthInPixels(prompt, _text);
        left = cx - (promptWidth + dc.getTextWidthInPixels("█", _text)) / 2;
        text(dc, left, dp(420.5), _text, prompt, GREEN, LEFT);
        _promptCursor = [left + promptWidth, dp(420.5)] as Array<Numeric>;
    }

    //! The cursors blink while the watch is awake and stay on once it sleeps.
    function drawOverlay(dc as Dc, clock as System.ClockTime, awake as Boolean) as Void {
        if (awake && clock.sec % 2 == 1) {
            return;
        }
        text(dc, _timeCursor[0], _timeCursor[1], _time, "_", GREEN, LEFT);
        text(dc, _promptCursor[0], _promptCursor[1], _text, "█", GREEN, LEFT);
    }

    function drawAlwaysOn(dc as Dc, clock as System.ClockTime) as Void {
        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();
        if (dc has :setAntiAlias) {
            dc.setAntiAlias(true);
        }
        refreshDate();
        var offset = aodOffset(clock);
        var x = cx + offset[0];
        var dy = offset[1];
        text(dc, x, dp(142.5) + dy, _text, "$ sleep --until=wrist", DIM, CENTER);
        text(dc, x, dp(210) + dy, _aodTime, timeText, AOD_DIGITS, CENTER);
        text(dc, x, dp(282.5) + dy, dateFontFor(shortDate), shortDate, DIM, CENTER);
    }

    private function dateFontFor(value as String) as FontType {
        return dateInOwnFont ? _text : fontFor(value, _text, Graphics.FONT_XTINY);
    }

    //! A left-aligned status row with its hold area.
    private function row(dc as Dc, y as Numeric, parts as Array<String or Number>, area as Number) as Void {
        var x = dp(34);
        var end = spans(dc, x, y, _text, parts);
        hit(area, x, y - dp(12), end, y + dp(12));
    }

    //! Two groups centered together on one line, each with its own hold area.
    private function pair(dc as Dc, y as Numeric, first as Array<String or Number>, firstArea as Number,
            second as Array<String or Number>, secondArea as Number) as Void {
        var x = cx - (spansWidth(dc, first) + spansWidth(dc, second)) / 2;
        var middle = spans(dc, x, y, _text, first);
        var end = spans(dc, middle, y, _text, second);
        hit(firstArea, x, y - dp(12), middle, y + dp(12));
        hit(secondArea, middle, y - dp(12), end, y + dp(12));
    }

    //! Draws [text, color, text, color, ...] one after another; returns the x where it ends.
    private function spans(dc as Dc, x as Numeric, y as Numeric, font as FontType,
            parts as Array<String or Number>) as Numeric {
        for (var i = 0; i + 1 < parts.size(); i += 2) {
            var value = parts[i] as String;
            text(dc, x, y, font, value, parts[i + 1] as Number, LEFT);
            x += dc.getTextWidthInPixels(value, font);
        }
        return x;
    }

    private function spansWidth(dc as Dc, parts as Array<String or Number>) as Number {
        var width = 0;
        for (var i = 0; i < parts.size(); i += 2) {
            width += dc.getTextWidthInPixels(parts[i] as String, _text);
        }
        return width;
    }

    //! A position or length in the 454 px design, in this screen's pixels.
    private function dp(value as Float or Number) as Float {
        return value * _scale;
    }

    //! "[#######...]": one # per full tenth.
    private function bar(fraction as Float) as String {
        var filled = (clamp01(fraction) * BAR).toNumber();
        var result = "[";
        for (var i = 0; i < BAR; i++) {
            result += i < filled ? "#" : ".";
        }
        return result + "]";
    }

    //! Bar color for a 0-100 level: red under `redBelow`, green over `greenAbove`, yellow between.
    private function levelColor(value as Number, redBelow as Number, greenAbove as Number) as Number {
        return value < redBelow ? RED : (value > greenAbove ? GREEN : YELLOW);
    }

    //! Pace against a goal spread evenly over the waking day: green on or ahead of pace (or
    //! goal reached), yellow from 66 % of pace, red further behind.
    private function stepsColor() as Number {
        var goal = data.stepGoal;
        var steps = data.steps;
        if (goal <= 0 || steps >= goal) {
            return GREEN;
        }
        var clock = System.getClockTime();
        var minute = clock.hour * 60 + clock.min;
        var expected = goal * clamp01((minute - WAKE_START_MIN) / (WAKE_END_MIN - WAKE_START_MIN).toFloat());
        if (steps >= expected) {
            return GREEN;
        }
        return steps >= expected * 0.66 ? YELLOW : RED;
    }

    //! By the watch's days-left estimate where it has one, else by percent.
    private function batteryColor() as Number {
        var days = data.batteryDays;
        if (days != null) {
            return days < 3 ? RED : (days > 7 ? GREEN : YELLOW);
        }
        return levelColor(data.battery, 20, 50);
    }

    private function pad(value as String, width as Number) as String {
        while (value.length() < width) {
            value = " " + value;
        }
        return value;
    }

    //! Seconds after midnight as the watch shows times (12/24 h), or "--:--".
    private function clockText(seconds as Number?) as String {
        if (seconds == null) {
            return "--:--";
        }
        var hour = (seconds / 3600) % 24;
        var minute = (seconds % 3600) / 60;
        if (System.getDeviceSettings().is24Hour) {
            return hour.format("%02d") + ":" + minute.format("%02d");
        }
        hour = hour % 12;
        return (hour == 0 ? 12 : hour).format("%d") + ":" + minute.format("%02d");
    }

    //! The date strings in the watch's language, rebuilt once a day.
    private function refreshDate() as Void {
        var now = Time.now();
        var info = Gregorian.info(now, Time.FORMAT_SHORT);
        var year = info.year as Number;
        var month = info.month as Number;
        var day = info.day as Number;
        var key = year * 10000 + month * 100 + day;
        if (key == _dateKey) {
            return;
        }
        _dateKey = key;
        var weekday = info.day_of_week as Number;
        formatDate(now, year, month, day, weekday, isoWeek(year, month, day, weekday));
    }

    //! Sets fullDate, shortDate and weekLabel; `weekday` is 1 = Sunday ... 7 = Saturday.
    protected function formatDate(now as Time.Moment, year as Number, month as Number, day as Number,
            weekday as Number, week as Number) as Void {
        var medium = Gregorian.info(now, Time.FORMAT_MEDIUM);
        shortDate = (medium.day_of_week as String) + " " + day.format("%02d") + " " + (medium.month as String);
        fullDate = shortDate + " " + year.format("%d");
        weekLabel = " wk" + week.format("%02d");
    }

    //! ISO 8601 week number; `weekday` is Gregorian's 1 = Sunday ... 7 = Saturday.
    private function isoWeek(year as Number, month as Number, day as Number, weekday as Number) as Number {
        var starts = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334] as Array<Number>;
        var leap = (year % 4 == 0 && year % 100 != 0) || year % 400 == 0;
        var dayOfYear = starts[month - 1] + day + (leap && month > 2 ? 1 : 0);
        var isoDay = (weekday + 5) % 7 + 1;
        var week = (dayOfYear - isoDay + 10) / 7;
        if (week < 1) {
            return weeksIn(year - 1);
        }
        return week > weeksIn(year) ? 1 : week;
    }

    //! 53 when the year starts on a Thursday, or on a Wednesday in a leap year.
    private function weeksIn(year as Number) as Number {
        return jan1Index(year) == 4 || jan1Index(year - 1) == 3 ? 53 : 52;
    }

    private function jan1Index(year as Number) as Number {
        return (year + year / 4 - year / 100 + year / 400) % 7;
    }
}
