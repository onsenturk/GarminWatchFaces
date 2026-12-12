import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class MotorsportClusterApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new MotorsportClusterView();
        return [view, new DashDelegate(view)];
    }
}
