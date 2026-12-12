import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class RossoApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new RossoView();
        return [view, new DashDelegate(view)];
    }
}
