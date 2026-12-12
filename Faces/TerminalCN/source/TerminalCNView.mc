import Toybox.Lang;
import Toybox.Time;

//! Terminal with Chinese output, whatever language the watch is set to: the status words and
//! a date as `date` prints it under zh_CN ("2026年12月12日 星期六", week "第50周"). The layout is
//! TerminalView's; the CN font draws a Chinese character two columns wide. Every Chinese
//! character used in this file goes into that font when make_faces.py runs.
class TerminalCNView extends TerminalView {
    private const WEEKDAYS = ["日", "一", "二", "三", "四", "五", "六"] as Array<String>;

    function initialize() {
        TerminalView.initialize();
        // The status labels are 6 columns wide, like "steps ".
        stepsLabel = "步数  ";
        batteryLabel = "电量  ";
        bodyLabel = "身体  ";
        caloriesLabel = "卡路里 ";
        weatherLabel = "  气温 ";
        messagesLabel = "通知 ";
        sunriseLabel = "  日出 ";
        sunsetLabel = "  日落 ";
        dateInOwnFont = true;
    }

    protected function formatDate(now as Time.Moment, year as Number, month as Number, day as Number,
            weekday as Number, week as Number) as Void {
        var name = WEEKDAYS[weekday - 1];
        shortDate = month.format("%d") + "月" + day.format("%d") + "日 周" + name;
        fullDate = year.format("%d") + "年" + month.format("%d") + "月" + day.format("%d") + "日 星期" + name;
        weekLabel = " 第" + week.format("%d") + "周";
    }
}
