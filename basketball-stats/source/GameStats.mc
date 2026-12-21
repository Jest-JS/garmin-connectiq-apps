import Toybox.Application;
import Toybox.Lang;

// Loggable actions. The first ACTION_COUNT are your own stats, in the order
// the selector on the stats screen cycles. The rest are scoreboard baskets by
// teammates (US) and opponents (THEM). Values are stored in the history, so
// never renumber them; only append.
enum {
    ACTION_TWO,
    ACTION_THREE,
    ACTION_FT,
    ACTION_REB,
    ACTION_AST,
    ACTION_US_1,
    ACTION_US_2,
    ACTION_US_3,
    ACTION_THEM_1,
    ACTION_THEM_2,
    ACTION_THEM_3
}
const ACTION_COUNT = 5;

const TEAM_US = 0;
const TEAM_THEM = 1;

// Scoreboard action for a team and a basket value of 1, 2 or 3.
function teamAction(team, value) {
    return (team == TEAM_US ? ACTION_US_1 : ACTION_THEM_1) + value - 1;
}

const STORAGE_KEY = "history";

// Label without the sign, e.g. "2 PTS". Prefix "+" when logging, "-" on undo.
function actionText(action) {
    if (action == ACTION_TWO) {
        return "2 PTS";
    } else if (action == ACTION_THREE) {
        return "3 PTS";
    } else if (action == ACTION_FT) {
        return "1 FT";
    } else if (action == ACTION_REB) {
        return "1 REB";
    } else if (action == ACTION_AST) {
        return "1 AST";
    } else if (action >= ACTION_THEM_1) {
        return (action - ACTION_THEM_1 + 1) + " THEM";
    }
    return (action - ACTION_US_1 + 1) + " US";
}

// Only the action history is persisted. Totals are rebuilt from it on load,
// so undo and the totals can never drift apart.
class GameStats {
    var points = 0;
    var rebounds = 0;
    var assists = 0;
    var freeThrows = 0;
    var twos = 0;
    var threes = 0;
    // Points by teammates only. Your own points count toward the team too;
    // use teamScore() for the scoreboard.
    var teammates = 0;
    var opponents = 0;

    private var _history = [];

    function initialize() {
        var saved = Application.Storage.getValue(STORAGE_KEY);
        if (saved instanceof Array) {
            for (var i = 0; i < saved.size(); i++) {
                record(saved[i]);
            }
        }
    }

    function teamScore() {
        return points + teammates;
    }

    function add(action) {
        record(action);
        save();
    }

    // Returns the undone action, or null when there is nothing to undo.
    function undo() {
        var n = _history.size();
        if (n == 0) {
            return null;
        }
        var action = _history[n - 1];
        _history = _history.slice(0, n - 1);
        apply(action, -1);
        save();
        return action;
    }

    function reset() {
        _history = [];
        points = 0;
        rebounds = 0;
        assists = 0;
        freeThrows = 0;
        twos = 0;
        threes = 0;
        teammates = 0;
        opponents = 0;
        save();
    }

    function save() {
        Application.Storage.setValue(STORAGE_KEY, _history);
    }

    private function record(action) {
        _history.add(action);
        apply(action, 1);
    }

    private function apply(action, delta) {
        if (action == ACTION_TWO) {
            twos += delta;
            points += 2 * delta;
        } else if (action == ACTION_THREE) {
            threes += delta;
            points += 3 * delta;
        } else if (action == ACTION_FT) {
            freeThrows += delta;
            points += delta;
        } else if (action == ACTION_REB) {
            rebounds += delta;
        } else if (action == ACTION_AST) {
            assists += delta;
        } else if (action >= ACTION_THEM_1) {
            opponents += (action - ACTION_THEM_1 + 1) * delta;
        } else if (action >= ACTION_US_1) {
            teammates += (action - ACTION_US_1 + 1) * delta;
        }
    }
}
