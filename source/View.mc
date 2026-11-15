import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class WatchFaceView extends WatchUi.WatchFace {

    private var _dateTime as DateTimeView?;
    private var _statusBar as StatusBarView?;
    private const LEFT_EDGE_PROPERTY = "LeftEdge";
    // These match the listEntry values in resources/settings/settings.xml
    private const LEFT_EDGE_STEPS = 1;
    private const LEFT_EDGE_HEART_RATE = 2;

    // Null unless the app settings ask for one, so its fonts aren't loaded for nothing
    private var _edgeBar as EdgeBarView?;
    private var _leftEdge as Number? = null;
    private var _theme as Theme;

    function initialize() {
        WatchFace.initialize();
        _theme = new Theme();
        loadLeftEdge();
    }

    // Picks up what was newly chosen in the app settings
    function reloadSettings() as Void {
        _theme = new Theme();
        loadLeftEdge();
    }

    // Replaces the bar only when the choice changed, so its fonts aren't reloaded
    private function loadLeftEdge() as Void {
        var leftEdge = Application.Properties.getValue(LEFT_EDGE_PROPERTY) as Number?;
        if (leftEdge == _leftEdge) {
            return;
        }
        _leftEdge = leftEdge;

        // Dropped first, so the old bar's fonts are freed before the new one loads its own
        _edgeBar = null;
        if (leftEdge == LEFT_EDGE_STEPS) {
            _edgeBar = new StepsBarView();
        } else if (leftEdge == LEFT_EDGE_HEART_RATE) {
            _edgeBar = new HeartRateBarView();
        }
    }

    // Load your resources here
    function onLayout(dc as Dc) as Void {
        setLayout(Rez.Layouts.WatchFace(dc));

        _dateTime = new DateTimeView(dc,
            View.findDrawableById("TimeLabel") as Text,
            View.findDrawableById("DateLabel") as Text,
            View.findDrawableById("AmPmLabel") as Text);
        _statusBar = new StatusBarView(dc);
    }

    // Called when this View is brought to the foreground. Restore
    // the state of this View and prepare it to be shown. This includes
    // loading resources into memory.
    function onShow() as Void {
    }

    // Update the view
    function onUpdate(dc as Dc) as Void {
        dc.setColor(_theme.time, _theme.background);
        dc.clear();

        (_dateTime as DateTimeView).draw(dc, _theme);
        (_statusBar as StatusBarView).draw(dc, _theme);

        var edgeBar = _edgeBar;
        if (edgeBar != null) {
            edgeBar.draw(dc, _theme);
        }
    }

    // Called when this View is removed from the screen. Save the
    // state of this View here. This includes freeing resources from
    // memory.
    function onHide() as Void {
    }

    // The user has just looked at their watch. Timers and animations may be started here.
    function onExitSleep() as Void {
    }

    // Terminate any active timers and prepare for slow updates.
    function onEnterSleep() as Void {
    }

}
