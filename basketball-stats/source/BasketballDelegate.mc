import Toybox.Attention;
import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

const HOLD_MS = 600;

function buzz(ms) {
    if (Attention has :vibrate) {
        Attention.vibrate([new Attention.VibeProfile(60, ms)]);
    }
}

// Two screens, switched by holding DOWN.
// Stats screen: UP/DOWN pick your action, START logs it.
// Scoreboard: UP switches US/THEM, DOWN cycles 1/2/3, START logs the basket.
// Both: BACK undoes the last entry from either screen (never exits; Exit is
// in the menu), hold UP for the game menu.
// Touch: tap the REB or AST number to log it directly, tap elsewhere to log
// the selected action, swipe to change the selection.
class BasketballDelegate extends WatchUi.BehaviorDelegate {
    private var _stats;
    private var _recorder;
    private var _view;
    private var _holdTimer;
    private var _holdFired = false;
    private var _selectedAtPress = ACTION_TWO;
    private var _basketAtPress = 2;

    function initialize(stats, recorder, view) {
        BehaviorDelegate.initialize();
        _stats = stats;
        _recorder = recorder;
        _view = view;
        _holdTimer = new Timer.Timer();
    }

    // Holding DOWN flips screens. A timer started on press fires after HOLD_MS
    // while the button is still down, so the flip doesn't wait for release.
    // The system also sends onNextPage for that press whatever these handlers
    // return. The simulator sends it on press, so the hold puts the selection
    // back; if a watch sends it on release instead, onNextPage drops it.
    function onKeyPressed(event) {
        if (event.getKey() == WatchUi.KEY_DOWN) {
            _holdFired = false;
            _selectedAtPress = _view.selected;
            _basketAtPress = _view.basket;
            _holdTimer.stop();
            _holdTimer.start(method(:onDownHeld), HOLD_MS, false);
        }
        return false;
    }

    function onKeyReleased(event) {
        if (event.getKey() == WatchUi.KEY_DOWN) {
            _holdTimer.stop();
        }
        return false;
    }

    function onDownHeld() as Void {
        _holdFired = true;
        _view.selected = _selectedAtPress;
        _view.basket = _basketAtPress;
        toggleScreen();
    }

    function toggleScreen() {
        _view.scoreboard = !_view.scoreboard;
        buzz(40);
        WatchUi.requestUpdate();
    }

    function onSelect() {
        log(_view.scoreboard ? teamAction(_view.team, _view.basket) : _view.selected);
        return true;
    }

    function onNextPage() {
        if (_holdFired) {
            _holdFired = false;
            return true;
        }
        if (_view.scoreboard) {
            _view.basket = _view.basket % 3 + 1;
        } else {
            _view.selected = (_view.selected + 1) % ACTION_COUNT;
        }
        WatchUi.requestUpdate();
        return true;
    }

    function onPreviousPage() {
        if (_view.scoreboard) {
            _view.team = _view.team == TEAM_US ? TEAM_THEM : TEAM_US;
        } else {
            _view.selected = (_view.selected + ACTION_COUNT - 1) % ACTION_COUNT;
        }
        WatchUi.requestUpdate();
        return true;
    }

    function onBack() {
        var undone = _stats.undo();
        if (undone == null) {
            // Nothing to undo. Don't exit: mashing Back mid-game shouldn't
            // close the app. Exit lives in the menu.
            _view.flash("HOLD UP");
            return true;
        }
        _recorder.update(_stats);
        buzz(30);
        _view.flash("-" + actionText(undone));
        return true;
    }

    function onMenu() {
        WatchUi.pushView(buildGameMenu(_stats, _recorder, _view), new GameMenuDelegate(_stats, _recorder, _view, self), WatchUi.SLIDE_UP);
        return true;
    }

    function onTap(event) {
        var xy = event.getCoordinates();
        var settings = System.getDeviceSettings();
        var y = xy[1];
        if (!_view.scoreboard && y > settings.screenHeight * TAP_SIDE_TOP && y < settings.screenHeight * TAP_SIDE_BOTTOM) {
            log(xy[0] < settings.screenWidth / 2 ? ACTION_REB : ACTION_AST);
            return true;
        }
        return onSelect();
    }

    private function log(action) {
        _stats.add(action);
        _recorder.update(_stats);
        buzz(80);
        _view.flash("+" + actionText(action));
    }
}
