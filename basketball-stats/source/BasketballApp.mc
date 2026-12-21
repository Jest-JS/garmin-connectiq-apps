import Toybox.Application;
import Toybox.Lang;
import Toybox.WatchUi;

class BasketballApp extends Application.AppBase {
    private var _stats;
    private var _recorder;

    function initialize() {
        AppBase.initialize();
        _stats = new GameStats();
        _recorder = new GameRecorder();
    }

    function onStop(state) {
        _stats.save();
        // The app is closing with a game on the clock: keep the activity
        // rather than lose it. Discarding is always an explicit menu choice.
        _recorder.save();
    }

    function getInitialView() {
        var view = new BasketballView(_stats, _recorder);
        return [view, new BasketballDelegate(_stats, _recorder, view)];
    }
}
