import Toybox.Lang;
import Toybox.System;

//! Store-screenshot data. Builds include exactly one of these: the real faces exclude the
//! `demo` annotation (shared.jungle), screenshot builds exclude `nodemo` (demo.jungle).
module Demo {
    (:nodemo)
    function apply(data as FaceData) as Void {
    }

    (:demo)
    function apply(data as FaceData) as Void {
        data.steps = 7420;
        data.stepGoal = 10000;
        data.calories = 2380;
        data.battery = 78;
        data.batteryDays = 9;
        data.bodyBattery = 64;
        data.recoveryHours = 18;
        data.tempHigh = 18;
        data.tempLow = 9;
        data.weather = WEATHER_PARTLY;
        data.night = false;
        data.notifications = 3;
        // The simulator's own sunrise and sunset are arbitrary, so show the next event of a winter day.
        var clock = System.getClockTime();
        var minute = clock.hour * 60 + clock.min;
        data.sunEventIsRise = minute < 7 * 60 + 18 || minute >= 16 * 60 + 41;
        data.sunEvent = data.sunEventIsRise ? 7 * 3600 + 18 * 60 : 16 * 3600 + 41 * 60;
    }
}
