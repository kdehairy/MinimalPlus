import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

const SCREEN_MARGIN = 2;

class WatchFaceView extends WatchUi.WatchFace {

    private var _timeFont as FontResource;

    function initialize() {
        WatchFace.initialize();
        _timeFont = WatchUi.loadResource(Rez.Fonts.TimeFont) as FontResource;
    }

    // Load your resources here
    function onLayout(dc as Dc) as Void {
        setLayout(Rez.Layouts.WatchFace(dc));

        var timeLabel = View.findDrawableById("TimeLabel") as Text;
        timeLabel.setFont(_timeFont);
        timeLabel.setLocation(leftEdgeForWidestTime(dc, timeLabel.locY), timeLabel.locY);
    }

    // The left edge that keeps the widest possible time inside the round screen
    private function leftEdgeForWidestTime(dc as Dc, timeY as Numeric) as Numeric {
        // The screen narrows away from its center, so the bottom of the digits is
        // the widest point that has to fit
        var radius = dc.getWidth() / 2.0;
        var dy = timeY + Graphics.getFontAscent(_timeFont) - dc.getHeight() / 2.0;
        var rightEdge = radius + Math.sqrt(radius * radius - dy * dy);

        var widestDigit = 0;
        for (var digit = 0; digit <= 9; digit++) {
            var width = dc.getTextWidthInPixels(digit.toString(), _timeFont);
            if (width > widestDigit) {
                widestDigit = width;
            }
        }

        var widestTime = 4 * widestDigit + dc.getTextWidthInPixels(":", _timeFont);
        return rightEdge - widestTime - SCREEN_MARGIN;
    }

    // Called when this View is brought to the foreground. Restore
    // the state of this View and prepare it to be shown. This includes
    // loading resources into memory.
    function onShow() as Void {
    }

    // Update the view
    function onUpdate(dc as Dc) as Void {
        // Get and show the current time
        var clockTime = System.getClockTime();
        var timeString = Lang.format("$1$:$2$", [clockTime.hour, clockTime.min.format("%02d")]);
        var timeLabel = View.findDrawableById("TimeLabel") as Text;
        timeLabel.setText(timeString);

        // Get and show the current date, ending at the right edge of the time
        var today = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        var dateString = Lang.format("$1$ $2$ $3$", [today.day_of_week, today.day, today.month]);
        var dateLabel = View.findDrawableById("DateLabel") as Text;
        dateLabel.setText(dateString);
        var timeRight = timeLabel.locX + dc.getTextWidthInPixels(timeString, _timeFont);
        dateLabel.setLocation(timeRight, dateLabel.locY);

        // Call the parent onUpdate function to redraw the layout
        View.onUpdate(dc);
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
