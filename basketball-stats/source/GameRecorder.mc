import Toybox.Activity;
import Toybox.ActivityRecording;
import Toybox.FitContributor;
import Toybox.Lang;

// Developer field ids in the FIT file. Never renumber: old activities keep them.
const FIELD_POINTS = 0;
const FIELD_REBOUNDS = 1;
const FIELD_ASSISTS = 2;
const FIELD_TEAM_SCORE = 3;
const FIELD_OPP_SCORE = 4;

// Wraps a Basketball activity recording. Heart rate and calories come from the
// watch automatically; the box score and final score are session fields.
class GameRecorder {
    private var _session = null;
    private var _points = null;
    private var _rebounds = null;
    private var _assists = null;
    private var _teamScore = null;
    private var _oppScore = null;

    function isRecording() {
        return _session != null;
    }

    function start(stats) {
        if (_session != null) {
            return;
        }
        _session = ActivityRecording.createSession({
            :name => "Basketball",
            :sport => Activity.SPORT_BASKETBALL,
            :subSport => Activity.SUB_SPORT_GENERIC
        });
        var opts = {:mesgType => FitContributor.MESG_TYPE_SESSION};
        _points = _session.createField("points", FIELD_POINTS, FitContributor.DATA_TYPE_UINT16, opts);
        _rebounds = _session.createField("rebounds", FIELD_REBOUNDS, FitContributor.DATA_TYPE_UINT16, opts);
        _assists = _session.createField("assists", FIELD_ASSISTS, FitContributor.DATA_TYPE_UINT16, opts);
        _teamScore = _session.createField("team_score", FIELD_TEAM_SCORE, FitContributor.DATA_TYPE_UINT16, opts);
        _oppScore = _session.createField("opp_score", FIELD_OPP_SCORE, FitContributor.DATA_TYPE_UINT16, opts);
        update(stats);
        _session.start();
    }

    // Call after every stat change. Session fields are written once, when the
    // activity is saved, so they always hold the final totals.
    function update(stats) {
        if (_session == null) {
            return;
        }
        _points.setData(stats.points);
        _rebounds.setData(stats.rebounds);
        _assists.setData(stats.assists);
        _teamScore.setData(stats.teamScore());
        _oppScore.setData(stats.opponents);
    }

    function save() {
        if (_session == null) {
            return;
        }
        _session.stop();
        _session.save();
        clear();
    }

    function discard() {
        if (_session == null) {
            return;
        }
        _session.stop();
        _session.discard();
        clear();
    }

    // Elapsed recording time in ms, or null when not recording.
    function elapsed() {
        if (_session == null) {
            return null;
        }
        var info = Activity.getActivityInfo();
        return info != null ? info.timerTime : null;
    }

    private function clear() {
        _session = null;
        _points = null;
        _rebounds = null;
        _assists = null;
        _teamScore = null;
        _oppScore = null;
    }
}
