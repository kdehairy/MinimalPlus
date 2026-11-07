import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class WatchFaceView extends WatchUi.WatchFace {

    private var _dateTime as DateTimeView?;
    private var _statusBar as StatusBarView?;
    private const LEFT_EDGE_PROPERTY = "LeftEdge";
    // This matches its listEntry value in resources/settings/settings.xml
    private const LEFT_EDGE_STEPS = 1;

    // Null unless the app settings ask for it, so its fonts aren't loaded for nothing
    private var _stepsBar as StepsBarView?;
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

    private function loadLeftEdge() as Void {
        if (Application.Properties.getValue(LEFT_EDGE_PROPERTY) != LEFT_EDGE_STEPS) {
            _stepsBar = null;
        } else if (_stepsBar == null) {
            _stepsBar = new StepsBarView();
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

        var stepsBar = _stepsBar;
        if (stepsBar != null) {
            stepsBar.draw(dc, _theme);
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
