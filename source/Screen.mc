import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;

// The geometry of the round screen
module Screen {

    // The leftmost x the round edge allows at a height
    function leftEdge(dc as Dc, y as Numeric) as Number {
        return Math.ceil(dc.getWidth() / 2.0 - visibleHalfWidth(dc, y)).toNumber();
    }

    // The rightmost x the round edge allows at a height
    function rightEdge(dc as Dc, y as Numeric) as Number {
        return (dc.getWidth() / 2.0 + visibleHalfWidth(dc, y)).toNumber();
    }

    // How far the round edge allows drawing either side of the center at a height
    function visibleHalfWidth(dc as Dc, y as Numeric) as Decimal {
        var radius = edgeRadius(dc);
        var dy = y - dc.getHeight() / 2.0;
        return Math.sqrt(radius * radius - dy * dy);
    }

    // The radius of the circle that drawing stays inside
    function edgeRadius(dc as Dc) as Decimal {
        var margin = 2;
        return dc.getWidth() / 2.0 - margin;
    }

}
