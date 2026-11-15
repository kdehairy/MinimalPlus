import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// Draws the top row: the notification icon, the Bluetooth alert and the battery
class StatusBarView {

    private const BATTERY_Y = 6;
    private const BATTERY_WIDTH = 26;
    private const BATTERY_HEIGHT = 12;
    private const BATTERY_TIP_WIDTH = 2;
    private const BATTERY_TIP_HEIGHT = 6;
    private const BATTERY_PADDING = 2;
    private const BATTERY_HALF_PERCENT = 50;
    private const BATTERY_LOW_PERCENT = 20;

    // Each icon font holds a single glyph, renumbered to this character by `make fonts`
    private const ICON_GLYPH = "A";
    private const BLUETOOTH_GAP = 6;

    private var _iconFont as FontResource;
    private var _notificationFont as FontResource;
    private var _batteryX as Number = 0;
    private var _notificationX as Number = 0;
    private var _notificationY as Number = 0;

    function initialize(dc as Dc) {
        _iconFont = WatchUi.loadResource(Rez.Fonts.IconFont) as FontResource;
        _notificationFont = WatchUi.loadResource(Rez.Fonts.NotificationFont) as FontResource;

        positionBattery(dc);
        positionNotification(dc);
    }

    function draw(dc as Dc, theme as Theme) as Void {
        var settings = System.getDeviceSettings();

        drawBattery(dc, theme);
        if (!settings.phoneConnected) {
            drawBluetoothAlert(dc, theme);
        }
        if (settings.notificationCount > 0) {
            drawNotification(dc, theme);
        }
    }

    // Puts the battery as far right as the round edge allows at its height
    private function positionBattery(dc as Dc) as Void {
        _batteryX = Screen.rightEdge(dc, BATTERY_Y) - BATTERY_WIDTH - BATTERY_TIP_WIDTH;
    }

    // Puts the notification icon as far left as the round edge allows, in line with the battery
    private function positionNotification(dc as Dc) as Void {
        _notificationY = BATTERY_Y + (BATTERY_HEIGHT - dc.getFontHeight(_notificationFont)) / 2;
        _notificationX = Screen.leftEdge(dc, _notificationY);
    }

    private function drawNotification(dc as Dc, theme as Theme) as Void {
        dc.setColor(theme.secondary, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_notificationX, _notificationY, _notificationFont, ICON_GLYPH,
            Graphics.TEXT_JUSTIFY_LEFT);
    }

    // A Bluetooth rune, just left of the battery
    private function drawBluetoothAlert(dc as Dc, theme as Theme) as Void {
        var y = BATTERY_Y + (BATTERY_HEIGHT - dc.getFontHeight(_iconFont)) / 2;

        dc.setColor(theme.alert, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_batteryX - BLUETOOTH_GAP, y, _iconFont, ICON_GLYPH,
            Graphics.TEXT_JUSTIFY_RIGHT);
    }

    // A battery outline, filled in proportion to the charge left. The whole icon
    // takes the color of the charge level.
    private function drawBattery(dc as Dc, theme as Theme) as Void {
        var percent = System.getSystemStats().battery;
        var tipY = BATTERY_Y + (BATTERY_HEIGHT - BATTERY_TIP_HEIGHT) / 2;
        var fillWidth = (BATTERY_WIDTH - 2 * BATTERY_PADDING) * percent / 100;

        dc.setColor(batteryColor(theme, percent), Graphics.COLOR_TRANSPARENT);
        dc.drawRectangle(_batteryX, BATTERY_Y, BATTERY_WIDTH, BATTERY_HEIGHT);
        dc.fillRectangle(_batteryX + BATTERY_WIDTH, tipY, BATTERY_TIP_WIDTH, BATTERY_TIP_HEIGHT);
        dc.fillRectangle(_batteryX + BATTERY_PADDING, BATTERY_Y + BATTERY_PADDING,
            fillWidth, BATTERY_HEIGHT - 2 * BATTERY_PADDING);
    }

    private function batteryColor(theme as Theme, percent as Float) as Number {
        if (percent <= BATTERY_LOW_PERCENT) {
            return theme.alert;
        }
        return percent < BATTERY_HALF_PERCENT ? theme.secondary : theme.muted;
    }

}
