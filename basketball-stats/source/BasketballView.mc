import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.Timer;
import Toybox.WatchUi;

// Pure 0xFF5500 so MIP screens (Fenix 6, 64 colours) show it without dithering.
const ACCENT = Graphics.COLOR_ORANGE;

// Vertical layout as fractions of screen height. The delegate reads the
// REB/AST band to map taps, so keep the two in sync through these constants.
const Y_CLOCK = 0.08;
const Y_POINTS = 0.32;
const Y_POINTS_LABEL = 0.50;
const Y_SIDE = 0.63;
const Y_SIDE_LABEL = 0.73;
const Y_PILL = 0.86;
const TAP_SIDE_TOP = 0.55;
const TAP_SIDE_BOTTOM = 0.78;

class BasketballView extends WatchUi.View {
    // Stats screen: which of your own actions START logs.
    var selected = ACTION_TWO;
    // Scoreboard screen: which team and basket value START logs.
    var scoreboard = false;
    var team = TEAM_THEM;
    var basket = 2;

    private var _stats;
    private var _recorder;
    private var _flash = null;
    private var _flashTimer;
    private var _clockTimer;

    function initialize(stats, recorder) {
        View.initialize();
        _stats = stats;
        _recorder = recorder;
        _flashTimer = new Timer.Timer();
        _clockTimer = new Timer.Timer();
    }

    function onShow() {
        // Once a second so the game timer ticks while recording.
        _clockTimer.start(method(:refresh), 1000, true);
    }

    function onHide() {
        _clockTimer.stop();
        _flashTimer.stop();
    }

    // Briefly replaces the selector pill with feedback such as "+2 PTS".
    function flash(text) {
        _flash = text;
        _flashTimer.stop();
        _flashTimer.start(method(:clearFlash), 900, false);
        WatchUi.requestUpdate();
    }

    function clearFlash() as Void {
        _flash = null;
        WatchUi.requestUpdate();
    }

    function refresh() as Void {
        WatchUi.requestUpdate();
    }

    function onUpdate(dc) {
        var w = dc.getWidth();
        var h = dc.getHeight();
        var cx = w / 2;

        dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_BLACK);
        dc.clear();

        drawHeader(dc, cx, h * Y_CLOCK);

        if (scoreboard) {
            drawScoreboard(dc, w, h);
            drawPill(dc, w, h, "+" + actionText(teamAction(team, basket)));
            return;
        }

        var isPoints = selected == ACTION_TWO || selected == ACTION_THREE || selected == ACTION_FT;
        drawStat(dc, cx, h * Y_POINTS, h * Y_POINTS_LABEL, Graphics.FONT_NUMBER_HOT, _stats.points, "PTS", isPoints);
        drawStat(dc, w * 0.30, h * Y_SIDE, h * Y_SIDE_LABEL, Graphics.FONT_NUMBER_MEDIUM, _stats.rebounds, "REB", selected == ACTION_REB);
        drawStat(dc, w * 0.70, h * Y_SIDE, h * Y_SIDE_LABEL, Graphics.FONT_NUMBER_MEDIUM, _stats.assists, "AST", selected == ACTION_AST);
        drawPill(dc, w, h, "+" + actionText(selected));
    }

    private function drawScoreboard(dc, w, h) {
        var cx = w / 2;
        var vcenter = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        drawStat(dc, w * 0.28, h * 0.44, h * 0.26, Graphics.FONT_NUMBER_HOT, _stats.teamScore(), "US", team == TEAM_US);
        drawStat(dc, w * 0.72, h * 0.44, h * 0.26, Graphics.FONT_NUMBER_HOT, _stats.opponents, "THEM", team == TEAM_THEM);
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(cx, h * 0.44, Graphics.FONT_MEDIUM, ":", vcenter);
        dc.drawText(cx, h * 0.66, Graphics.FONT_XTINY, "YOU " + _stats.points + " PTS", vcenter);
    }

    // Outlined pill with the action START will log, or a filled one with
    // feedback right after logging or undoing.
    private function drawPill(dc, w, h, label) {
        var cx = w / 2;
        var vcenter = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        var font = Graphics.FONT_SMALL;
        var pw = w * 0.46;
        var ph = dc.getFontHeight(font) + 6;
        var px = cx - pw / 2;
        var py = h * Y_PILL - ph / 2;
        if (_flash != null) {
            dc.setColor(ACCENT, Graphics.COLOR_TRANSPARENT);
            dc.fillRoundedRectangle(px, py, pw, ph, ph / 2);
            dc.setColor(Graphics.COLOR_BLACK, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, h * Y_PILL, font, _flash, vcenter);
        } else {
            dc.setColor(ACCENT, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(2);
            dc.drawRoundedRectangle(px, py, pw, ph, ph / 2);
            dc.drawText(cx, h * Y_PILL, font, label, vcenter);
        }
    }

    private function drawStat(dc, x, y, labelY, font, value, label, active) {
        var vcenter = Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER;
        dc.setColor(active ? ACCENT : Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, y, font, value.toString(), vcenter);
        dc.setColor(active ? ACCENT : Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x, labelY, Graphics.FONT_XTINY, label, vcenter);
    }

    // Game timer with a red dot while recording, otherwise the time of day.
    private function drawHeader(dc, cx, y) {
        var font = Graphics.FONT_XTINY;
        var elapsed = _recorder.elapsed();
        if (elapsed == null) {
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(cx, y, font, clockText(), Graphics.TEXT_JUSTIFY_CENTER);
            return;
        }
        var text = durationText(elapsed);
        var r = dc.getFontHeight(font) / 5;
        var tw = dc.getTextWidthInPixels(text, font);
        var x = cx - (tw + 3 * r) / 2;
        dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);
        dc.fillCircle(x + r, y + dc.getFontHeight(font) / 2, r);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(x + 3 * r, y, font, text, Graphics.TEXT_JUSTIFY_LEFT);
    }

    private function durationText(ms) {
        var secs = ms / 1000;
        var mins = secs / 60;
        if (mins >= 60) {
            return (mins / 60).format("%d") + ":" + (mins % 60).format("%02d") + ":" + (secs % 60).format("%02d");
        }
        return mins.format("%d") + ":" + (secs % 60).format("%02d");
    }

    private function clockText() {
        var t = System.getClockTime();
        var hour = t.hour;
        if (!System.getDeviceSettings().is24Hour) {
            hour = hour % 12;
            if (hour == 0) {
                hour = 12;
            }
        }
        return hour.format("%d") + ":" + t.min.format("%02d");
    }
}
