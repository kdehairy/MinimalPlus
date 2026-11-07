import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

class WatchFaceView extends WatchUi.WatchFace {

    private var _dateTime as DateTimeView?;
    private var _statusBar as StatusBarView?;

    function initialize() {
        WatchFace.initialize();
    }

    // Load your resources here
    function onLayout(dc as Dc) as Void {
        setLayout(Rez.Layouts.WatchFace(dc));

        _dateTime = new DateTimeView(dc,
            View.findDrawableById("TimeLabel") as Text,
            View.findDrawableById("DateLabel") as Text);
        _statusBar = new StatusBarView(dc);
    }

    // Called when this View is brought to the foreground. Restore
    // the state of this View and prepare it to be shown. This includes
    // loading resources into memory.
    function onShow() as Void {
    }

    // Update the view
    function onUpdate(dc as Dc) as Void {
        (_dateTime as DateTimeView).update();

        // Call the parent onUpdate function to redraw the layout
        View.onUpdate(dc);

        (_statusBar as StatusBarView).draw(dc);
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
