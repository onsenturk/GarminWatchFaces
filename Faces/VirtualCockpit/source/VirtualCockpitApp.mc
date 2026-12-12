import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class VirtualCockpitApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new VirtualCockpitView();
        return [view, new DashDelegate(view)];
    }
}
