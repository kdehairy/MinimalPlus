import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.WatchUi;

// Draws today's steps as a share of the daily goal: a bar along the curve of the
// left edge, with an icon at its foot and the count beside the icon
class StepsBarView {

    private const BAR_WIDTH = 6;
    // The bar's lower end, where the fill starts. 180 degrees is 9 o'clock.
    private const START_DEGREES = 220;
    private const SWEEP_DEGREES = 80;
    private const ICON_Y = 148;
    private const COUNT_GAP = 4;
    private const SLASH_WIDTH = 8;
    // The icon font holds a single glyph, renumbered to this character by `make fonts`
    private const ICON_GLYPH = "A";

    private var _iconFont as FontResource;
    private var _countFont as FontResource;

    function initialize() {
        _iconFont = WatchUi.loadResource(Rez.Fonts.StepsFont) as FontResource;
        _countFont = WatchUi.loadResource(Rez.Fonts.StepCountFont) as FontResource;
    }

    function draw(dc as Dc, theme as Theme) as Void {
        var info = ActivityMonitor.getInfo();
        var steps = info.steps;
        var goal = info.stepGoal;

        drawBar(dc, theme, stepsFillDegrees(steps, goal));

        var iconX = drawIcon(dc, theme);
        if (steps != null && goal != null) {
            drawCount(dc, theme, iconX + dc.getTextWidthInPixels(ICON_GLYPH, _iconFont) + COUNT_GAP, steps, goal);
        }
    }

    // Sits at the foot of the bar. Its bottom corner is the first part to reach the round
    // edge. Returns where its left edge ended up.
    private function drawIcon(dc as Dc, theme as Theme) as Number {
        var x = Screen.leftEdge(dc, ICON_Y + dc.getFontHeight(_iconFont));

        dc.setColor(theme.secondary, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, ICON_Y, _iconFont, ICON_GLYPH, Graphics.TEXT_JUSTIFY_LEFT);
        return x;
    }

    // Ends level with the icon's bottom. The count font has no slash, so it's drawn as a line.
    private function drawCount(dc as Dc, theme as Theme, x as Number, steps as Number, goal as Number) as Void {
        var height = dc.getFontHeight(_countFont);
        var y = ICON_Y + dc.getFontHeight(_iconFont) - height;
        var stepsText = steps.toString();

        dc.setColor(theme.secondary, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, _countFont, stepsText, Graphics.TEXT_JUSTIFY_LEFT);

        var slashX = x + dc.getTextWidthInPixels(stepsText, _countFont);
        dc.drawLine(slashX, y + height - 1, slashX + SLASH_WIDTH - 1, y);

        dc.drawText(slashX + SLASH_WIDTH, y, _countFont, goal.toString(), Graphics.TEXT_JUSTIFY_LEFT);
    }

    private function drawBar(dc as Dc, theme as Theme, fillDegrees as Number) as Void {
        var x = dc.getWidth() / 2.0;
        var y = dc.getHeight() / 2.0;
        var radius = Screen.edgeRadius(dc) - BAR_WIDTH / 2.0;

        dc.setPenWidth(BAR_WIDTH);

        dc.setColor(theme.muted, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(x, y, radius, Graphics.ARC_CLOCKWISE, START_DEGREES, START_DEGREES - SWEEP_DEGREES);

        // Equal start and end angles would draw a complete circle
        if (fillDegrees > 0) {
            dc.setColor(theme.secondary, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(x, y, radius, Graphics.ARC_CLOCKWISE, START_DEGREES, START_DEGREES - fillDegrees);
        }

        // The pen width stays set on the dc, so the next drawing would inherit it
        dc.setPenWidth(1);
    }

    // How much of the sweep the steps fill, full once the goal is reached
    private function stepsFillDegrees(steps as Number?, goal as Number?) as Number {
        if (steps == null || goal == null || goal <= 0) {
            return 0;
        }
        if (steps > goal) {
            steps = goal;
        }
        return SWEEP_DEGREES * steps / goal;
    }

}
