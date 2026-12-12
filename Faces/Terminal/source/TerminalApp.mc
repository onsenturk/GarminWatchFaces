import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class TerminalApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new TerminalView();
        return [view, new DashDelegate(view)];
    }
}
