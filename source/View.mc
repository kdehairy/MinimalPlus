import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.WatchUi;

const SCREEN_MARGIN = 2;

const BATTERY_Y = 6;
const BATTERY_WIDTH = 26;
const BATTERY_HEIGHT = 12;
const BATTERY_TIP_WIDTH = 2;
const BATTERY_TIP_HEIGHT = 6;
const BATTERY_PADDING = 2;
const BATTERY_HALF_PERCENT = 50;
const BATTERY_LOW_PERCENT = 20;

const NOTIFICATION_GLYPH = 0xF0E0;
const BLUETOOTH_GLYPH = 0xF294;
const BLUETOOTH_GAP = 6;

class WatchFaceView extends WatchUi.WatchFace {

    private var _timeFont as FontResource;
    private var _iconFont as FontResource;
    private var _notificationFont as FontResource;
    private var _batteryX as Number = 0;
    private var _notificationX as Number = 0;
    private var _notificationY as Number = 0;

    function initialize() {
        WatchFace.initialize();
        _timeFont = WatchUi.loadResource(Rez.Fonts.TimeFont) as FontResource;
        _iconFont = WatchUi.loadResource(Rez.Fonts.IconFont) as FontResource;
        _notificationFont = WatchUi.loadResource(Rez.Fonts.NotificationFont) as FontResource;
    }

    // Load your resources here
    function onLayout(dc as Dc) as Void {
        setLayout(Rez.Layouts.WatchFace(dc));

        var timeLabel = View.findDrawableById("TimeLabel") as Text;
        timeLabel.setFont(_timeFont);
        timeLabel.setLocation(leftEdgeForWidestTime(dc, timeLabel.locY), timeLabel.locY);

        positionBattery(dc);
        positionNotification(dc);
    }

    // How far the round edge allows drawing either side of the center at a height
    private function visibleHalfWidth(dc as Dc, y as Numeric) as Decimal {
        var radius = dc.getWidth() / 2.0 - SCREEN_MARGIN;
        var dy = y - dc.getHeight() / 2.0;
        return Math.sqrt(radius * radius - dy * dy);
    }

    // Puts the battery as far right as the round edge allows at its height
    private function positionBattery(dc as Dc) as Void {
        var right = dc.getWidth() / 2.0 + visibleHalfWidth(dc, BATTERY_Y);
        _batteryX = (right - BATTERY_WIDTH - BATTERY_TIP_WIDTH).toNumber();
    }

    // Puts the notification icon as far left as the round edge allows, in line with the battery
    private function positionNotification(dc as Dc) as Void {
        _notificationY = BATTERY_Y + (BATTERY_HEIGHT - dc.getFontHeight(_notificationFont)) / 2;
        _notificationX = Math.ceil(dc.getWidth() / 2.0 - visibleHalfWidth(dc, _notificationY)).toNumber();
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

        // Drawn after the layout, which would otherwise paint over it
        drawBattery(dc);
        if (!System.getDeviceSettings().phoneConnected) {
            drawBluetoothAlert(dc);
        }
        if (System.getDeviceSettings().notificationCount > 0) {
            drawNotification(dc);
        }
    }

    private function drawNotification(dc as Dc) as Void {
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_notificationX, _notificationY, _notificationFont, NOTIFICATION_GLYPH.toChar().toString(),
            Graphics.TEXT_JUSTIFY_LEFT);
    }

    // A red Bluetooth rune, just left of the battery
    private function drawBluetoothAlert(dc as Dc) as Void {
        var y = BATTERY_Y + (BATTERY_HEIGHT - dc.getFontHeight(_iconFont)) / 2;

        dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_batteryX - BLUETOOTH_GAP, y, _iconFont, BLUETOOTH_GLYPH.toChar().toString(),
            Graphics.TEXT_JUSTIFY_RIGHT);
    }

    // A battery outline, filled in proportion to the charge left
    private function drawBattery(dc as Dc) as Void {
        var percent = System.getSystemStats().battery;
        var color = percent < BATTERY_HALF_PERCENT ? Graphics.COLOR_LT_GRAY : Graphics.COLOR_DK_GRAY;
        var tipY = BATTERY_Y + (BATTERY_HEIGHT - BATTERY_TIP_HEIGHT) / 2;

        dc.setColor(color, Graphics.COLOR_TRANSPARENT);
        dc.drawRectangle(_batteryX, BATTERY_Y, BATTERY_WIDTH, BATTERY_HEIGHT);
        dc.fillRectangle(_batteryX + BATTERY_WIDTH, tipY, BATTERY_TIP_WIDTH, BATTERY_TIP_HEIGHT);

        var fillColor = percent <= BATTERY_LOW_PERCENT ? Graphics.COLOR_RED : color;
        var fillWidth = (BATTERY_WIDTH - 2 * BATTERY_PADDING) * percent / 100;

        dc.setColor(fillColor, Graphics.COLOR_TRANSPARENT);
        dc.fillRectangle(_batteryX + BATTERY_PADDING, BATTERY_Y + BATTERY_PADDING,
            fillWidth, BATTERY_HEIGHT - 2 * BATTERY_PADDING);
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
