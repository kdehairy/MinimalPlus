import Toybox.Activity;
import Toybox.ActivityMonitor;
import Toybox.Lang;
import Toybox.UserProfile;

// The current heart rate, with the bar filled from the resting heart rate (empty)
// to the max heart rate (full), both from the user profile: the values its heart
// rate zones are built on
class HeartRateBarView extends EdgeBarView {

    function initialize() {
        EdgeBarView.initialize(Rez.Fonts.HeartFont);
    }

    protected function read() as Void {
        var heartRate = currentHeartRate();
        var resting = UserProfile.getProfile().restingHeartRate;
        var max = maxHeartRate();

        _value = heartRate;
        if (heartRate == null || resting == null || max == null || max <= resting) {
            _fill = null;
        } else {
            _fill = (heartRate - resting).toFloat() / (max - resting);
        }
    }

    // The heart rate the watch is reading now, or else its latest recorded sample
    private function currentHeartRate() as Number? {
        var info = Activity.getActivityInfo();
        if (info != null && info.currentHeartRate != null) {
            return info.currentHeartRate;
        }

        var sample = ActivityMonitor.getHeartRateHistory(1, true).next();
        if (sample != null && sample.heartRate != ActivityMonitor.INVALID_HR_SAMPLE) {
            return sample.heartRate;
        }
        return null;
    }

    // The profile's max heart rate, which is the top of its heart rate zones
    private function maxHeartRate() as Number? {
        var zones = UserProfile.getHeartRateZones(UserProfile.HR_ZONE_SPORT_GENERIC);
        return zones.size() > 0 ? zones[zones.size() - 1] : null;
    }

}
