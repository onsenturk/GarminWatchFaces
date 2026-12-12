import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class TerminalCNApp extends Application.AppBase {

    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() as [Views] or [Views, InputDelegates] {
        var view = new TerminalCNView();
        return [view, new DashDelegate(view)];
    }
}
