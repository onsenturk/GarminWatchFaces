import Toybox.Lang;
import Toybox.Test;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.Weather;

//! Regression: the date must refresh when only the month changes, e.g. when the face comes
//! back from weeks behind a long activity on the same day of the month.
(:test)
function calendarRefreshesWhenOnlyTheMonthChanges(logger as Test.Logger) as Boolean {
    var data = new FaceData();
    data.refreshCalendar(Gregorian.moment({:year => 2026, :month => 10, :day => 24, :hour => 12}));
    var before = data.monthShort;
    data.refreshCalendar(Gregorian.moment({:year => 2026, :month => 11, :day => 24, :hour => 12}));
    logger.debug(before + " -> " + data.monthShort);
    return !before.equals(data.monthShort) && data.dayText.equals("24");
}

//! The recovery ring fills once per 24 h: [hours left, cycle, hours into the cycle].
(:test)
function recoveryRingStartsANewCycleEvery24Hours(logger as Test.Logger) as Boolean {
    var data = new FaceData();
    var cases = [
        [0, 0, 0], [1, 0, 1], [5, 0, 5], [24, 0, 24], [25, 1, 1], [30, 1, 6],
        [48, 1, 24], [49, 2, 1], [72, 2, 24], [73, 3, 1], [96, 3, 24]
    ] as Array<Array<Number>>;
    var passed = true;
    for (var i = 0; i < cases.size(); i++) {
        var c = cases[i];
        data.setRecovery(c[0]);
        if (data.recoveryCycle != c[1] || data.recoveryCycleHours != c[2]) {
            logger.error(c[0] + " h -> cycle " + data.recoveryCycle + ", " + data.recoveryCycleHours + " h");
            passed = false;
        }
    }
    data.setRecovery(null);
    return passed && data.recoveryCycle == 0 && data.recoveryCycleHours == 0;
}

//! Every Garmin weather condition maps to an icon; unknown or missing ones show none.
(:test)
function weatherConditionsMapToIcons(logger as Test.Logger) as Boolean {
    var data = new FaceData();
    var cases = [
        [Weather.CONDITION_CLEAR, WEATHER_CLEAR],
        [Weather.CONDITION_FAIR, WEATHER_CLEAR],
        [Weather.CONDITION_PARTLY_CLOUDY, WEATHER_PARTLY],
        [Weather.CONDITION_THIN_CLOUDS, WEATHER_PARTLY],
        [Weather.CONDITION_MOSTLY_CLOUDY, WEATHER_CLOUDY],
        [Weather.CONDITION_CLOUDY, WEATHER_CLOUDY],
        [Weather.CONDITION_RAIN, WEATHER_RAIN],
        [Weather.CONDITION_DRIZZLE, WEATHER_RAIN],
        [Weather.CONDITION_CLOUDY_CHANCE_OF_RAIN, WEATHER_RAIN],
        [Weather.CONDITION_SNOW, WEATHER_SNOW],
        [Weather.CONDITION_FLURRIES, WEATHER_SNOW],
        [Weather.CONDITION_WINTRY_MIX, WEATHER_SLEET],
        [Weather.CONDITION_ICE_SNOW, WEATHER_SLEET],
        [Weather.CONDITION_THUNDERSTORMS, WEATHER_STORM],
        [Weather.CONDITION_CHANCE_OF_THUNDERSTORMS, WEATHER_STORM],
        [Weather.CONDITION_WINDY, WEATHER_WIND],
        [Weather.CONDITION_SQUALL, WEATHER_WIND],
        [Weather.CONDITION_FOG, WEATHER_FOG],
        [Weather.CONDITION_HAZE, WEATHER_FOG],
        [Weather.CONDITION_UNKNOWN, WEATHER_NONE],
        [99, WEATHER_NONE],
        [-1, WEATHER_NONE]
    ] as Array<Array<Number>>;
    var passed = data.weatherKind(null) == WEATHER_NONE;
    for (var i = 0; i < cases.size(); i++) {
        var kind = data.weatherKind(cases[i][0]);
        if (kind != cases[i][1]) {
            logger.error("condition " + cases[i][0] + " -> " + kind + ", expected " + cases[i][1]);
            passed = false;
        }
    }
    return passed;
}
