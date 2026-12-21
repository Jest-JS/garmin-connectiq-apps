import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

function buildGameMenu(stats, recorder, view) {
    var menu = new WatchUi.Menu2({:title => "Game"});
    if (recorder.isRecording()) {
        menu.addItem(new WatchUi.MenuItem("Save activity", "Ends the recording", :save, null));
        menu.addItem(new WatchUi.MenuItem("Discard activity", "Stats are kept", :discard, null));
    } else {
        var hint = stats.points + stats.rebounds + stats.assists + stats.teammates + stats.opponents > 0 ? "Keeps current stats" : "Basketball activity";
        menu.addItem(new WatchUi.MenuItem("Start recording", hint, :record, null));
    }
    var screen = view.scoreboard ? "My stats" : "Scoreboard";
    menu.addItem(new WatchUi.MenuItem(screen, "Or hold DOWN", :toggleScreen, null));
    var made = "FT " + stats.freeThrows + "  2P " + stats.twos + "  3P " + stats.threes;
    menu.addItem(new WatchUi.MenuItem("Shots made", made, :summary, null));
    menu.addItem(new WatchUi.MenuItem("New game", "Clears all stats", :newGame, null));
    var exitHint = recorder.isRecording() ? "Saves the activity" : "Stats are kept";
    menu.addItem(new WatchUi.MenuItem("Exit", exitHint, :exit, null));
    return menu;
}

class GameMenuDelegate extends WatchUi.Menu2InputDelegate {
    private var _stats;
    private var _recorder;
    private var _view;
    private var _main;

    function initialize(stats, recorder, view, main) {
        Menu2InputDelegate.initialize();
        _stats = stats;
        _recorder = recorder;
        _view = view;
        _main = main;
    }

    function onSelect(item) {
        var id = item.getId();
        if (id == :record) {
            _recorder.start(_stats);
            close();
            buzz(200);
            _view.flash("REC");
        } else if (id == :save) {
            _recorder.save();
            close();
            buzz(200);
            _view.flash("SAVED");
        } else if (id == :toggleScreen) {
            close();
            _main.toggleScreen();
        } else if (id == :discard) {
            close();
            confirm("Discard activity?", method(:doDiscard));
        } else if (id == :newGame) {
            close();
            confirm("Start a new game?", method(:doNewGame));
        } else if (id == :exit) {
            _stats.save();
            _recorder.save();
            System.exit();
        } else {
            close();
        }
    }

    function doDiscard() as Void {
        _recorder.discard();
        _view.flash("DISCARDED");
    }

    function doNewGame() as Void {
        _stats.reset();
        _recorder.update(_stats);
        WatchUi.requestUpdate();
    }

    private function close() {
        WatchUi.popView(WatchUi.SLIDE_IMMEDIATE);
    }

    private function confirm(question, onYes) {
        WatchUi.pushView(new WatchUi.Confirmation(question), new ConfirmDelegate(onYes), WatchUi.SLIDE_IMMEDIATE);
    }
}

class ConfirmDelegate extends WatchUi.ConfirmationDelegate {
    private var _onYes;

    function initialize(onYes) {
        ConfirmationDelegate.initialize();
        _onYes = onYes;
    }

    function onResponse(response) {
        if (response == WatchUi.CONFIRM_YES) {
            _onYes.invoke();
        }
        return true;
    }
}
