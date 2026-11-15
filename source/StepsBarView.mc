import Toybox.ActivityMonitor;
import Toybox.Lang;

// Today's steps, with the bar filled toward the daily goal
class StepsBarView extends EdgeBarView {

    function initialize() {
        EdgeBarView.initialize(Rez.Fonts.StepsFont);
    }

    protected function read() as Void {
        var info = ActivityMonitor.getInfo();
        var steps = info.steps;
        var goal = info.stepGoal;

        _value = steps;
        _fill = (steps != null && goal != null && goal > 0) ? steps.toFloat() / goal : null;
    }

}
