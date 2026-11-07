import Toybox.ActivityMonitor;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

// Draws today's steps as a share of the daily goal: a bar along the curve of the
// left edge, with an icon at its foot and the count beside the icon
class StepsBarView {

    private const BAR_WIDTH = 6;
    // The bar's lower end, where the fill starts. 180 degrees is 9 o'clock.
    private const START_DEGREES = 220;
    private const SWEEP_DEGREES = 80.0;
    private const SEGMENT_COUNT = 10;
    private const SEGMENT_GAP_DEGREES = 2.0;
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

        drawBar(dc, theme, litSegments(steps, goal));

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

    // Shares the icon's baseline. The count font has no slash, so it's drawn as a line.
    private function drawCount(dc as Dc, theme as Theme, x as Number, steps as Number, goal as Number) as Void {
        var ascent = Graphics.getFontAscent(_countFont);
        var y = ICON_Y + Graphics.getFontAscent(_iconFont) - ascent;
        var stepsText = steps.toString();

        dc.setColor(theme.secondary, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, _countFont, stepsText, Graphics.TEXT_JUSTIFY_LEFT);

        var slashX = x + dc.getTextWidthInPixels(stepsText, _countFont);
        dc.drawLine(slashX, y + ascent - 1, slashX + SLASH_WIDTH - 1, y);

        dc.drawText(slashX + SLASH_WIDTH, y, _countFont, goal.toString(), Graphics.TEXT_JUSTIFY_LEFT);
    }

    // Lit segments rise from the bottom. The rest stay in the base color, like an LCD's unlit segments.
    private function drawBar(dc as Dc, theme as Theme, litSegments as Number) as Void {
        var pitch = (SWEEP_DEGREES + SEGMENT_GAP_DEGREES) / SEGMENT_COUNT;

        for (var i = 0; i < SEGMENT_COUNT; i++) {
            var color = i < litSegments ? theme.secondary : theme.muted;
            dc.setColor(color, Graphics.COLOR_TRANSPARENT);

            var lower = START_DEGREES - i * pitch;
            drawSegment(dc, lower, lower - pitch + SEGMENT_GAP_DEGREES);
        }
    }

    // A rectangle following the curve
    private function drawSegment(dc as Dc, lower as Decimal, upper as Decimal) as Void {
        var outer = Screen.edgeRadius(dc);
        var inner = outer - BAR_WIDTH;

        dc.fillPolygon([
            pointAt(dc, lower, outer),
            pointAt(dc, upper, outer),
            pointAt(dc, upper, inner),
            pointAt(dc, lower, inner)
        ]);
    }

    private function pointAt(dc as Dc, degrees as Decimal, radius as Decimal) as [Numeric, Numeric] {
        var radians = Math.toRadians(degrees);
        return [
            dc.getWidth() / 2.0 + radius * Math.cos(radians),
            dc.getHeight() / 2.0 - radius * Math.sin(radians)
        ];
    }

    // How many segments the steps light, all of them once the goal is reached
    private function litSegments(steps as Number?, goal as Number?) as Number {
        if (steps == null || goal == null || goal <= 0) {
            return 0;
        }
        if (steps > goal) {
            steps = goal;
        }
        return SEGMENT_COUNT * steps / goal;
    }

}
