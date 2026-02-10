using Toybox.WatchUi;
using Toybox.Graphics;
using Toybox.Lang;
using Toybox.Application;
using Toybox.Application.Storage;
using Toybox.Application.Properties;
using Toybox.ActivityMonitor;

(:glance)
class StepGoalGlanceView extends WatchUi.GlanceView {
    function initialize() {
        GlanceView.initialize();
    }

    function onUpdate(dc) {
        var accSteps = Storage.getValue("accSteps");
        if (accSteps == null) { accSteps = 0; }

        var todaySteps = 0;
        if (Toybox has :ActivityMonitor && ActivityMonitor has :getInfo) {
            var info = ActivityMonitor.getInfo();
            if (info != null && info has :steps && info.steps != null) {
                todaySteps = info.steps;
            }
        }

        var goal = getPropertyNum("goal", 3650000);
        var starting = getPropertyNum("startingSteps", 0);
        var completed = starting + accSteps + todaySteps;
        var pct = 0;
        if (goal > 0) {
            pct = ((completed.toFloat() / goal.toFloat()) * 100).toNumber();
        }

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        var h = dc.getHeight();
        var fontH = dc.getFontHeight(Graphics.FONT_GLANCE);
        var startY = (h - (fontH * 2)) / 2;

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(0, startY, Graphics.FONT_GLANCE,
            Lang.format("Step Goal  $1$%", [pct]),
            Graphics.TEXT_JUSTIFY_LEFT);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(0, startY + fontH, Graphics.FONT_GLANCE,
            Lang.format("$1$ / $2$", [formatNum(completed), formatNum(goal)]),
            Graphics.TEXT_JUSTIFY_LEFT);
    }

    hidden function formatNum(num) {
        if (num >= 1000000) {
            var m = (num / 1000000).toNumber();
            var k = ((num - m * 1000000) / 1000).toNumber();
            var r = num - m * 1000000 - k * 1000;
            return Lang.format("$1$,$2$,$3$", [m, k.format("%03d"), r.format("%03d")]);
        }
        if (num >= 1000) {
            var thousands = (num / 1000).toNumber();
            var remainder = num - (thousands * 1000);
            return Lang.format("$1$,$2$", [thousands, remainder.format("%03d")]);
        }
        return num.format("%d");
    }

    hidden function getPropertyNum(key, defaultVal) {
        try {
            if (Properties has :getValue) {
                var val = Properties.getValue(key);
                if (val != null && val instanceof Number) {
                    return val;
                }
            }
        } catch (e) {}
        return defaultVal;
    }
}
