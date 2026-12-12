import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class BlackSeriesApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new BlackSeriesView();
        return [view, new DashDelegate(view)];
    }
}
