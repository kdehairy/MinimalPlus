import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

// Draws the layout's time and date labels
class DateTimeView {

    private var _timeFont as FontResource;
    private var _timeLabel as Text;
    private var _dateLabel as Text;

    function initialize(dc as Dc, timeLabel as Text, dateLabel as Text) {
        _timeFont = WatchUi.loadResource(Rez.Fonts.TimeFont) as FontResource;
        _timeLabel = timeLabel;
        _dateLabel = dateLabel;

        _timeLabel.setFont(_timeFont);
        // The screen narrows away from its center, so the bottom of the digits is
        // the point that has to fit
        var timeBottom = _timeLabel.locY + Graphics.getFontAscent(_timeFont);
        _timeLabel.setLocation(Screen.rightEdge(dc, timeBottom), _timeLabel.locY);

        // The date ends at the same right edge as the time
        _dateLabel.setLocation(_timeLabel.locX, _dateLabel.locY);
    }

    function draw(dc as Dc, theme as Theme) as Void {
        var clockTime = System.getClockTime();
        _timeLabel.setText(Lang.format("$1$:$2$", [clockTime.hour, clockTime.min.format("%02d")]));
        _timeLabel.setColor(theme.time);
        _timeLabel.draw(dc);

        var today = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        _dateLabel.setText(Lang.format("$1$ $2$ $3$", [today.day_of_week, today.day, today.month]));
        _dateLabel.setColor(theme.secondary);
        _dateLabel.draw(dc);
    }

}
