import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;

// The colors of the theme chosen in the app settings
class Theme {

    private const PROPERTY_KEY = "Theme";
    // These match the listEntry values in resources/settings/settings.xml
    private const ID_CLASSIC = 0;
    private const ID_BLUE = 1;

    var background as Number;
    // The time, the AM/PM label and the steps bar's fill
    var time as Number;
    // The date, the notification icon, the battery between low and half charge, the steps icon and count
    var secondary as Number;
    // The battery at half charge or above and the steps bar's base
    var muted as Number;
    // The Bluetooth alert and a low battery
    var alert as Number;

    function initialize() {
        var id = Application.Properties.getValue(PROPERTY_KEY);

        if (id == ID_BLUE) {
            background = Graphics.COLOR_BLACK;
            time = Graphics.COLOR_BLUE;
            secondary = Graphics.COLOR_BLUE;
            muted = Graphics.COLOR_DK_BLUE;
            alert = Graphics.COLOR_RED;
        } else if (id == ID_CLASSIC) {
            background = Graphics.COLOR_BLACK;
            time = Graphics.COLOR_WHITE;
            secondary = Graphics.COLOR_LT_GRAY;
            muted = Graphics.COLOR_DK_GRAY;
            alert = Graphics.COLOR_RED;
        } else {
            // Casio LCD, the default and the fallback for an unknown value
            background = Graphics.COLOR_WHITE;
            time = Graphics.COLOR_BLACK;
            secondary = Graphics.COLOR_DK_GRAY;
            muted = Graphics.COLOR_LT_GRAY;
            alert = Graphics.COLOR_DK_RED;
        }
    }

}
