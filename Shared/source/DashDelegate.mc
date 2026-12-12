import Toybox.Lang;
import Toybox.WatchUi;

//! Touch and hold on an item opens its Garmin glance, the same way Garmin's faces open the
//! glance behind a complication (API 4.2+ touch watches).
class DashDelegate extends WatchUi.WatchFaceDelegate {
    private var _view as DashView;

    function initialize(view as DashView) {
        WatchFaceDelegate.initialize();
        _view = view;
    }

    //! Returning false leaves other holds to the system (e.g. the watch face menu).
    function onPress(clickEvent as WatchUi.ClickEvent) as Boolean {
        var point = clickEvent.getCoordinates();
        var area = _view.areaAt(point[0], point[1]);
        return area != AREA_NONE && openDetails(area);
    }

    (:typecheck(false))
    private function openDetails(area as Number) as Boolean {
        if (!(Toybox has :Complications)) {
            return false;
        }
        var types = {
            AREA_STEPS => Toybox.Complications.COMPLICATION_TYPE_STEPS,
            AREA_CALORIES => Toybox.Complications.COMPLICATION_TYPE_CALORIES,
            AREA_BATTERY => Toybox.Complications.COMPLICATION_TYPE_BATTERY,
            AREA_BODY_BATTERY => Toybox.Complications.COMPLICATION_TYPE_BODY_BATTERY,
            AREA_RECOVERY => Toybox.Complications.COMPLICATION_TYPE_RECOVERY_TIME,
            AREA_WEATHER => Toybox.Complications.COMPLICATION_TYPE_HIGH_LOW_TEMPERATURE,
            AREA_CALENDAR => Toybox.Complications.COMPLICATION_TYPE_CALENDAR_EVENTS,
            AREA_NOTIFICATIONS => Toybox.Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT,
            AREA_SUNRISE => Toybox.Complications.COMPLICATION_TYPE_SUNRISE,
            AREA_SUNSET => Toybox.Complications.COMPLICATION_TYPE_SUNSET
        };
        var type = types.get(area);
        if (type == null) {
            return false;
        }
        try {
            Toybox.Complications.exitTo(new Toybox.Complications.Id(type));
            return true;
        } catch (e) {
            return false;
        }
    }
}
