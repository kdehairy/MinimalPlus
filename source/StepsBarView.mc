import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Draws today's steps as a share of the daily goal, along the curve of the left edge
class StepsBarView {

    private const BAR_WIDTH = 6;
    // The bar's lower end, where the fill starts. 180 degrees is 9 o'clock.
    private const START_DEGREES = 220;
    private const SWEEP_DEGREES = 80;
    private const ICON_Y = 148;
    // The icon font holds a single glyph, renumbered to this character by `make fonts`
    private const ICON_GLYPH = "A";

    private var _iconFont as FontResource;

    function initialize() {
        _iconFont = WatchUi.loadResource(Rez.Fonts.StepsFont) as FontResource;
    }

    function draw(dc as Dc, theme as Theme) as Void {
        drawBar(dc, theme);
        drawIcon(dc, theme);
    }

    // Sits at the foot of the bar. Its bottom corner is the first part to reach the round edge.
    private function drawIcon(dc as Dc, theme as Theme) as Void {
        var x = Screen.leftEdge(dc, ICON_Y + dc.getFontHeight(_iconFont));

        dc.setColor(theme.secondary, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, ICON_Y, _iconFont, ICON_GLYPH, Graphics.TEXT_JUSTIFY_LEFT);
    }

    private function drawBar(dc as Dc, theme as Theme) as Void {
        var x = dc.getWidth() / 2.0;
        var y = dc.getHeight() / 2.0;
        var radius = Screen.edgeRadius(dc) - BAR_WIDTH / 2.0;

        dc.setPenWidth(BAR_WIDTH);

        dc.setColor(theme.muted, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(x, y, radius, Graphics.ARC_CLOCKWISE, START_DEGREES, START_DEGREES - SWEEP_DEGREES);

        // Equal start and end angles would draw a complete circle
        var fillDegrees = stepsFillDegrees();
        if (fillDegrees > 0) {
            dc.setColor(theme.secondary, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(x, y, radius, Graphics.ARC_CLOCKWISE, START_DEGREES, START_DEGREES - fillDegrees);
        }

        // The pen width stays set on the dc, so the next drawing would inherit it
        dc.setPenWidth(1);
    }

    // How much of the sweep the steps fill, full once the goal is reached
    private function stepsFillDegrees() as Number {
        var info = ActivityMonitor.getInfo();
        var steps = info.steps;
        var goal = info.stepGoal;

        if (steps == null || goal == null || goal <= 0) {
            return 0;
        }
        if (steps > goal) {
            steps = goal;
        }
        return SWEEP_DEGREES * steps / goal;
    }

}
