import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

// Draws the layout's time and date labels
class DateTimeView {

    private const AM_PM_GAP = 3;

    // Empty space inside the fonts' glyph cells, from their .fnt files. A DSEG7 "1" sits
    // at the right of its cell, unlike the other digits.
    private const TIME_DIGIT_LEFT_PADDING = 5;
    private const TIME_ONE_LEFT_PADDING = 28;
    private const AM_PM_RIGHT_PADDING = 2;
    // The date font's ascent, from its .fnt file: how far below the top of its line its
    // letters end. The date and AM/PM labels both use it.
    private const DATE_FONT_ASCENT = 23;
    // From the date's baseline to the top of the time digits
    private const DATE_TIME_GAP = 3;

    private var _timeFont as FontResource;
    private var _timeLabel as Text;
    private var _dateLabel as Text;
    private var _amPmLabel as Text;

    function initialize(dc as Dc, timeLabel as Text, dateLabel as Text, amPmLabel as Text) {
        _timeFont = WatchUi.loadResource(Rez.Fonts.TimeFont) as FontResource;
        _timeLabel = timeLabel;
        _dateLabel = dateLabel;
        _amPmLabel = amPmLabel;

        _timeLabel.setFont(_timeFont);
        // The screen narrows away from its center, so the bottom of the digits is
        // the point that has to fit
        var timeBottom = _timeLabel.locY + Graphics.getFontAscent(_timeFont);
        _timeLabel.setLocation(Screen.rightEdge(dc, timeBottom), _timeLabel.locY);

        // The date ends at the same right edge as the time, its baseline just above the
        // digits, so a bigger date font grows upward
        _dateLabel.setLocation(_timeLabel.locX, _timeLabel.locY - DATE_TIME_GAP - DATE_FONT_ASCENT);

        // Level with the bottom of the digits
        _amPmLabel.setLocation(0, timeBottom - DATE_FONT_ASCENT);
    }

    function draw(dc as Dc, theme as Theme) as Void {
        var clockTime = System.getClockTime();
        var is24Hour = System.getDeviceSettings().is24Hour;
        var timeText = Lang.format("$1$:$2$", [displayHour(clockTime.hour, is24Hour), clockTime.min.format("%02d")]);
        _timeLabel.setText(timeText);
        _timeLabel.setColor(theme.time);
        _timeLabel.draw(dc);

        var today = Gregorian.info(Time.now(), Time.FORMAT_MEDIUM);
        _dateLabel.setText(Lang.format("$1$ $2$ $3$", [today.day_of_week, today.day, today.month]));
        _dateLabel.setColor(theme.secondary);
        _dateLabel.draw(dc);

        if (!is24Hour) {
            drawAmPm(dc, theme, clockTime.hour < 12 ? "AM" : "PM", timeText);
        }
    }

    // Its right edge sits a small gap from the first digit's left edge
    private function drawAmPm(dc as Dc, theme as Theme, text as String, timeText as String) as Void {
        var startsWithOne = timeText.substring(0, 1).equals("1");
        var firstDigitPadding = startsWithOne ? TIME_ONE_LEFT_PADDING : TIME_DIGIT_LEFT_PADDING;
        var timeLeft = _timeLabel.locX - dc.getTextWidthInPixels(timeText, _timeFont) + firstDigitPadding;

        _amPmLabel.setLocation(timeLeft + AM_PM_RIGHT_PADDING - AM_PM_GAP, _amPmLabel.locY);
        _amPmLabel.setText(text);
        _amPmLabel.setColor(theme.time);
        _amPmLabel.draw(dc);
    }

    // Follows the watch's time format. In 12-hour time, midnight and noon show as 12.
    private function displayHour(hour as Number, is24Hour as Boolean) as Number {
        if (is24Hour) {
            return hour;
        }
        var hour12 = hour % 12;
        return hour12 == 0 ? 12 : hour12;
    }

}
