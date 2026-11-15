import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.WatchUi;

// A reading shown along the curve of the left edge: a segmented bar filled from the
// bottom, with an icon at its foot and the reading's value beside the icon. Subclasses
// supply the icon and, in read(), the value and how full the bar is.
class EdgeBarView {

    private const BAR_WIDTH = 8;
    // The bar's lower end, where the fill starts. 180 degrees is 9 o'clock.
    private const START_DEGREES = 220;
    private const SWEEP_DEGREES = 80.0;
    private const SEGMENT_COUNT = 10;
    private const SEGMENT_GAP_DEGREES = 2.0;
    private const ICON_Y = 148;
    private const COUNT_GAP = 4;
    // Each icon font holds a single glyph, renumbered to this character by `make fonts`
    private const ICON_GLYPH = "A";

    private var _iconFont as FontResource;
    private var _countFont as FontResource;

    // Set by read(): the value shown beside the icon, and the share of the bar to fill,
    // from 0 to 1. Either is null when the watch has no reading.
    protected var _value as Number? = null;
    protected var _fill as Float? = null;

    function initialize(iconFont as ResourceId) {
        _iconFont = WatchUi.loadResource(iconFont) as FontResource;
        _countFont = WatchUi.loadResource(Rez.Fonts.StepCountFont) as FontResource;
    }

    // Sets _value and _fill from the watch's current data
    protected function read() as Void {
    }

    function draw(dc as Dc, theme as Theme) as Void {
        read();

        drawBar(dc, theme, litSegments(_fill));

        var iconX = drawIcon(dc, theme);
        var value = _value;
        if (value != null) {
            drawCount(dc, theme, iconX + dc.getTextWidthInPixels(ICON_GLYPH, _iconFont) + COUNT_GAP, value);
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

    // Shares the icon's baseline
    private function drawCount(dc as Dc, theme as Theme, x as Number, value as Number) as Void {
        var y = ICON_Y + Graphics.getFontAscent(_iconFont) - Graphics.getFontAscent(_countFont);

        dc.setColor(theme.secondary, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, _countFont, value.toString(), Graphics.TEXT_JUSTIFY_LEFT);
    }

    // Lit segments rise from the bottom. The rest stay in the base color, like an LCD's unlit segments.
    private function drawBar(dc as Dc, theme as Theme, litSegments as Number) as Void {
        var pitch = (SWEEP_DEGREES + SEGMENT_GAP_DEGREES) / SEGMENT_COUNT;

        for (var i = 0; i < SEGMENT_COUNT; i++) {
            var color = i < litSegments ? theme.time : theme.muted;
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

    // How many whole segments the fill lights, kept between none and all of them
    private function litSegments(fill as Float?) as Number {
        if (fill == null || fill <= 0) {
            return 0;
        }
        if (fill >= 1) {
            return SEGMENT_COUNT;
        }
        return (SEGMENT_COUNT * fill).toNumber();
    }

}
