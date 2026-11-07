import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;

// The colors of the theme chosen in the app settings
class Theme {

    private const PROPERTY_KEY = "Theme";
    // These match the listEntry values in resources/settings/settings.xml
    private const ID_BLUE = 1;
    private const ID_CASIO_LCD = 2;

    var background as Number;
    var time as Number;
    // The date, the notification icon, the battery below half charge, the steps bar's fill and icon
    var secondary as Number;
    // The battery at half charge or above, the steps bar's base and the step count
    var muted as Number;
    // The Bluetooth alert and a low battery's fill
    var alert as Number;

    function initialize() {
        var id = Application.Properties.getValue(PROPERTY_KEY);

        if (id == ID_BLUE) {
            background = Graphics.COLOR_BLACK;
            time = Graphics.COLOR_BLUE;
            secondary = Graphics.COLOR_BLUE;
            muted = Graphics.COLOR_DK_BLUE;
            alert = Graphics.COLOR_RED;
        } else if (id == ID_CASIO_LCD) {
            background = Graphics.COLOR_WHITE;
            time = Graphics.COLOR_BLACK;
            secondary = Graphics.COLOR_DK_GRAY;
            muted = Graphics.COLOR_LT_GRAY;
            alert = Graphics.COLOR_DK_RED;
        } else {
            // Classic, also the fallback for an unknown value
            background = Graphics.COLOR_BLACK;
            time = Graphics.COLOR_WHITE;
            secondary = Graphics.COLOR_LT_GRAY;
            muted = Graphics.COLOR_DK_GRAY;
            alert = Graphics.COLOR_RED;
        }
    }

}
