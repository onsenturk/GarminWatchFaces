import Toybox.ActivityMonitor;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.UserProfile;
import Toybox.Weather;

//! Weather icons (Draw.weather), one per group of Weather.CONDITION_* values.
enum {
    WEATHER_NONE,
    WEATHER_CLEAR,
    WEATHER_PARTLY,
    WEATHER_CLOUDY,
    WEATHER_RAIN,
    WEATHER_SNOW,
    WEATHER_SLEET,
    WEATHER_STORM,
    WEATHER_WIND,
    WEATHER_FOG
}

//! Reads and caches everything the face shows, so drawing never touches
//! the sensor/system APIs more than once per minute.
class FaceData {
    // The phone pushes weather roughly every 15-60 min; re-reading more often is wasted work.
    private const WEATHER_REFRESH_MIN = 15;
    // Hide high/low temperatures that are older than this (phone out of range).
    private const WEATHER_MAX_AGE_SEC = 6 * 3600;

    var dayText as String = "";
    var monthShort as String = "";
    var aodDate as String = "";
    var weekInitials as Array<String> = [] as Array<String>;
    var todayIndex as Number = 0;

    var steps as Number = 0;
    var stepGoal as Number = 0;
    var battery as Number = 0;
    var batteryDays as Number? = null;
    var calories as Number? = null;
    var hasRecovery as Boolean = false;
    var recoveryHours as Number? = null;
    // The recovery ring fills once per 24 h: the cycle the time left is in (0 = first day)
    // and the hours into it (1-24).
    var recoveryCycle as Number = 0;
    var recoveryCycleHours as Number = 0;
    var hasBodyBattery as Boolean = false;
    var bodyBattery as Number? = null;
    var tempHigh as Number? = null;
    var tempLow as Number? = null;
    var weather as Number = WEATHER_NONE;
    var night as Boolean = false;
    var notifications as Number = 0;
    // The next sunrise or sunset in seconds after local midnight (tomorrow's sunrise after
    // sunset), or null where the watch can't tell.
    var sunEvent as Number? = null;
    var sunEventIsRise as Boolean = true;

    private var _dateKey as Number = -1;
    private var _year as Number = 0;
    private var _hour as Number = -1;
    private var _restingKcalPerDay as Float? = null;
    private var _weatherReadAt as Number = -1;
    private var _highC as Float? = null;
    private var _lowC as Float? = null;
    // Seconds after local midnight, or null where the watch can't tell.
    private var _sunrise as Number? = null;
    private var _sunset as Number? = null;

    function initialize() {
        hasRecovery = ActivityMonitor.Info has :timeToRecovery;
        hasBodyBattery = (Toybox has :Complications)
            || ((Toybox has :SensorHistory) && (Toybox.SensorHistory has :getBodyBatteryHistory));
    }

    //! Rebuilds the date strings and week strip once per day, in the watch's language.
    function refreshCalendar(now as Time.Moment) as Void {
        var info = Gregorian.info(now, Time.FORMAT_SHORT);
        var day = info.day as Number;
        // The whole date, not just the day of the month: the face can sit unseen behind an
        // app or a long activity and come back on the same day number weeks later.
        var key = (info.year as Number) * 10000 + (info.month as Number) * 100 + day;
        if (key == _dateKey) {
            return;
        }
        _dateKey = key;
        _year = info.year as Number;
        var medium = Gregorian.info(now, Time.FORMAT_MEDIUM);
        dayText = day.format("%d");
        monthShort = (medium.month as String).toUpper();
        aodDate = (medium.day_of_week as String).toUpper() + " " + dayText;
        buildWeekStrip(info.day_of_week as Number);
        // Age may have changed and profile edits should be picked up.
        _hour = -1;
        _weatherReadAt = -1;
    }

    //! Weekday initials starting at the user's first day of the week.
    private function buildWeekStrip(today as Number) as Void {
        var first = System.getDeviceSettings().firstDayOfWeek as Number;
        todayIndex = (today - first + 7) % 7;
        // Noon keeps whole-day steps on the right date across DST changes.
        var noon = Time.today().add(new Time.Duration(12 * 3600));
        var names = [] as Array<String>;
        for (var i = 0; i < 7; i++) {
            var moment = noon.add(new Time.Duration((i - todayIndex) * 86400));
            names.add((Gregorian.info(moment, Time.FORMAT_MEDIUM).day_of_week as String).toUpper());
        }
        // CJK abbreviations share their first character (周一, 周二...), so use the last one there.
        var useLast = initial(names[0], false).equals(initial(names[1], false))
            && initial(names[1], false).equals(initial(names[2], false));
        weekInitials = [] as Array<String>;
        for (var i = 0; i < 7; i++) {
            weekInitials.add(initial(names[i], useLast));
        }
    }

    private function initial(name as String, last as Boolean) as String {
        var length = name.length();
        if (length == 0) {
            return "";
        }
        return (last ? name.substring(length - 1, length) : name.substring(0, 1)) as String;
    }

    //! Reads activity, battery and weather data. Called at most once per minute.
    function refreshMetrics(clock as System.ClockTime) as Void {
        var settings = System.getDeviceSettings();
        var minuteOfDay = clock.hour * 60 + clock.min;

        if (clock.hour != _hour) {
            _hour = clock.hour;
            _restingKcalPerDay = restingKcalPerDay();
        }

        var act = ActivityMonitor.getInfo();
        var value = act.steps;
        steps = value != null ? value : 0;
        value = act.stepGoal;
        stepGoal = value != null ? value : 0;

        // Garmin's projection: what you've burned so far plus resting burn for the rest of the day.
        // Burned already includes today's resting calories, so it can't be lower than their
        // share up to now; the floor keeps the total sane when a device or the simulator
        // reports less (e.g. 0).
        var burned = act.calories;
        var resting = _restingKcalPerDay;
        if (burned == null) {
            calories = null;
        } else if (resting == null) {
            calories = burned;
        } else {
            var restingSoFar = Math.round(resting * minuteOfDay / 1440.0).toNumber();
            if (burned < restingSoFar) {
                burned = restingSoFar;
            }
            calories = burned + Math.round(resting * (1440 - minuteOfDay) / 1440.0).toNumber();
        }

        if (act has :timeToRecovery) {
            setRecovery(act.timeToRecovery);
        }
        if (hasBodyBattery) {
            bodyBattery = readBodyBattery();
        }

        var stats = System.getSystemStats();
        var level = Math.round(stats.battery).toNumber();
        battery = level < 0 ? 0 : (level > 100 ? 100 : level);
        // The watch's own runtime estimate; under a day the percentage says more.
        batteryDays = null;
        if (stats has :batteryInDays) {
            var days = stats.batteryInDays;
            if (days != null && days >= 1.0) {
                batteryDays = days.toNumber();
            }
        }

        if (_weatherReadAt < 0 || _highC == null || minuteOfDay < _weatherReadAt
                || minuteOfDay - _weatherReadAt >= WEATHER_REFRESH_MIN) {
            _weatherReadAt = minuteOfDay;
            readWeather();
            readSun();
        }
        // Converted every minute so a °C/°F change shows without waiting for the next read.
        var fahrenheit = settings.temperatureUnits == System.UNIT_STATUTE;
        tempHigh = toDisplayTemp(_highC, fahrenheit);
        tempLow = toDisplayTemp(_lowC, fahrenheit);
        night = isNight(minuteOfDay);
        nextSunEvent(minuteOfDay);
        var count = settings.notificationCount;
        notifications = count != null ? count : 0;
    }

    private function nextSunEvent(minuteOfDay as Number) as Void {
        var sunrise = _sunrise;
        var sunset = _sunset;
        sunEvent = null;
        if (sunrise == null || sunset == null) {
            return;
        }
        var second = minuteOfDay * 60;
        sunEventIsRise = second < sunrise || second >= sunset;
        sunEvent = sunEventIsRise ? sunrise : sunset;
    }

    //! Splits the recovery time into 24 h cycles: 30 h left is the second cycle (1), 6 h in.
    function setRecovery(hours as Number?) as Void {
        recoveryHours = hours;
        recoveryCycle = 0;
        recoveryCycleHours = 0;
        if (hours != null && hours > 0) {
            recoveryCycle = (hours - 1) / 24;
            recoveryCycleHours = hours - recoveryCycle * 24;
        }
    }

    //! The watch's own body battery where it publishes it (API 4.2+), else the newest
    //! sensor-history sample (API 3.3+).
    (:typecheck(false))
    private function readBodyBattery() as Number? {
        var value = null;
        if (Toybox has :Complications) {
            try {
                value = Toybox.Complications.getComplication(
                    new Toybox.Complications.Id(Toybox.Complications.COMPLICATION_TYPE_BODY_BATTERY)).value;
            } catch (e) {
                value = null;
            }
        }
        if (value == null && (Toybox has :SensorHistory) && (Toybox.SensorHistory has :getBodyBatteryHistory)) {
            var history = Toybox.SensorHistory.getBodyBatteryHistory({:period => 1});
            var sample = history != null ? history.next() : null;
            if (sample != null) {
                value = sample.data;
            }
        }
        if (value == null) {
            return null;
        }
        value = value.toNumber();
        return value < 0 ? 0 : (value > 100 ? 100 : value);
    }

    //! Sunrise and sunset come from the watch's complications (API 4.2+), which need no
    //! location permission.
    (:typecheck(false))
    private function readSun() as Void {
        _sunrise = null;
        _sunset = null;
        if (Toybox has :Complications) {
            try {
                _sunrise = Toybox.Complications.getComplication(
                    new Toybox.Complications.Id(Toybox.Complications.COMPLICATION_TYPE_SUNRISE)).value;
                _sunset = Toybox.Complications.getComplication(
                    new Toybox.Complications.Id(Toybox.Complications.COMPLICATION_TYPE_SUNSET)).value;
            } catch (e) {
                _sunrise = null;
                _sunset = null;
            }
        }
    }

    //! Night between sunset and sunrise; where those are unknown, 20:00 to 6:00.
    private function isNight(minuteOfDay as Number) as Boolean {
        var sunrise = _sunrise;
        var sunset = _sunset;
        if (sunrise != null && sunset != null) {
            var second = minuteOfDay * 60;
            return second < sunrise || second >= sunset;
        }
        return minuteOfDay < 6 * 60 || minuteOfDay >= 20 * 60;
    }

    //! The icon for a Weather.CONDITION_* value (0-53): one WEATHER_* digit per condition.
    function weatherKind(condition as Number?) as Number {
        var kinds = "123458769964744455663622444479948969889918856456566620";
        if (condition == null || condition < 0 || condition >= kinds.length()) {
            return WEATHER_NONE;
        }
        var kind = (kinds.substring(condition, condition + 1) as String).toNumber();
        return kind != null ? kind : WEATHER_NONE;
    }

    private function readWeather() as Void {
        _highC = null;
        _lowC = null;
        weather = WEATHER_NONE;
        if (!(Toybox has :Weather)) {
            return;
        }
        var conditions = Weather.getCurrentConditions();
        if (conditions == null) {
            return;
        }
        var observed = conditions.observationTime;
        if (observed != null && Time.now().subtract(observed).value() > WEATHER_MAX_AGE_SEC) {
            return;
        }
        var high = conditions.highTemperature;
        var low = conditions.lowTemperature;
        _highC = high != null ? high.toFloat() : null;
        _lowC = low != null ? low.toFloat() : null;
        weather = weatherKind(conditions.condition);
    }

    private function toDisplayTemp(celsius as Float?, fahrenheit as Boolean) as Number? {
        if (celsius == null) {
            return null;
        }
        var degrees = celsius;
        if (fahrenheit) {
            degrees = degrees * 1.8 + 32.0;
        }
        return Math.round(degrees).toNumber();
    }

    //! Daily resting (BMR) calories as Garmin computes them from the user profile.
    //! Coefficients reverse-engineered by the Connect IQ community; they match the
    //! watch's own resting calories to within a few kcal.
    private function restingKcalPerDay() as Float? {
        var profile = UserProfile.getProfile();
        var weightGrams = profile.weight;
        var heightCm = profile.height;
        var birthYear = profile.birthYear;
        if (weightGrams == null || heightCm == null || birthYear == null || weightGrams <= 0 || heightCm <= 0) {
            return null;
        }
        if (birthYear < 100) {
            birthYear += 1900;
        }
        var offset = -96.2;
        var gender = profile.gender;
        if (gender == UserProfile.GENDER_MALE) {
            offset = 5.2;
        } else if (gender == UserProfile.GENDER_FEMALE) {
            offset = -197.6;
        }
        var age = _year - birthYear;
        var kcal = offset - 6.116 * age + 7.628 * heightCm + 0.0122 * weightGrams;
        return kcal > 0 ? kcal.toFloat() : null;
    }
}
