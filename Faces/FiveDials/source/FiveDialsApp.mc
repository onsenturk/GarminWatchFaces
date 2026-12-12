import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class FiveDialsApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new FiveDialsView();
        return [view, new DashDelegate(view)];
    }
}
