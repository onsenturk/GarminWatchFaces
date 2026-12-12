import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class HotHatchApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new HotHatchView();
        return [view, new DashDelegate(view)];
    }
}
