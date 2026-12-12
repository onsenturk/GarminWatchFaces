import Toybox.Lang;
import Toybox.WatchUi;

//! Touch and hold on an item opens its Garmin glance (steps, calories, battery, body battery,
//! recovery, weather, calendar, notifications, sunrise/sunset), the same way Garmin's faces
//! open the glance behind a
//! complication (API 4.2+ touch watches).
class DailyDashDelegate extends WatchUi.WatchFaceDelegate {
    private var _view as DailyDashView;

    function initialize(view as DailyDashView) {
        WatchFaceDelegate.initialize();
        _view = view;
    }

    //! Returning false leaves other holds to the system (e.g. the watch face menu).
    function onPress(clickEvent as WatchUi.ClickEvent) as Boolean {
        var point = clickEvent.getCoordinates();
        var area = _view.areaAt(point[0], point[1]);
        return area != AREA_NONE && openDetails(area);
    }

    // Complications and every type used here exist from API 4.2; older watches never call onPress.
    (:typecheck(false))
    private function openDetails(area as Number) as Boolean {
        if (!(Toybox has :Complications)) {
            return false;
        }
        var type;
        switch (area) {
            case AREA_STEPS:
                type = Toybox.Complications.COMPLICATION_TYPE_STEPS;
                break;
            case AREA_CALORIES:
                type = Toybox.Complications.COMPLICATION_TYPE_CALORIES;
                break;
            case AREA_BATTERY:
                type = Toybox.Complications.COMPLICATION_TYPE_BATTERY;
                break;
            case AREA_BODY_BATTERY:
                type = Toybox.Complications.COMPLICATION_TYPE_BODY_BATTERY;
                break;
            case AREA_RECOVERY:
                type = Toybox.Complications.COMPLICATION_TYPE_RECOVERY_TIME;
                break;
            case AREA_WEATHER:
                type = Toybox.Complications.COMPLICATION_TYPE_HIGH_LOW_TEMPERATURE;
                break;
            case AREA_CALENDAR:
                type = Toybox.Complications.COMPLICATION_TYPE_CALENDAR_EVENTS;
                break;
            case AREA_NOTIFICATIONS:
                type = Toybox.Complications.COMPLICATION_TYPE_NOTIFICATION_COUNT;
                break;
            case AREA_SUNRISE:
                type = Toybox.Complications.COMPLICATION_TYPE_SUNRISE;
                break;
            case AREA_SUNSET:
                type = Toybox.Complications.COMPLICATION_TYPE_SUNSET;
                break;
            default:
                return false;
        }
        try {
            Toybox.Complications.exitTo(new Toybox.Complications.Id(type));
            return true;
        } catch (e) {
            // That glance isn't available on this watch; leave the hold to the system.
            return false;
        }
    }
}
