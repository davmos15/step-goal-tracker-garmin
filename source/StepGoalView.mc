using Toybox.WatchUi;
using Toybox.Graphics;
using Toybox.Lang;
using Toybox.System;
using Toybox.Application;
using Toybox.Application.Storage;
using Toybox.Application.Properties;
using Toybox.ActivityMonitor;
using Toybox.Time;
using Toybox.Time.Gregorian;

class StepGoalView extends WatchUi.View {
    // Page constants
    enum {
        PAGE_OVERVIEW = 0,
        PAGE_PACE = 1,
        PAGE_SETTINGS = 2,
        PAGE_COUNT = 3
    }

    // Color indices (must match settings.xml listEntry values)
    enum {
        COLOR_BLUE = 0,
        COLOR_GREEN = 1,
        COLOR_YELLOW = 2,
        COLOR_RED = 3,
        COLOR_ORANGE = 4,
        COLOR_PURPLE = 5,
        COLOR_WHITE = 6
    }

    // Goal type constants
    enum {
        GOAL_YEARLY = 0,
        GOAL_MONTHLY = 1,
        GOAL_DAILY = 2
    }

    hidden const COLOR_MAP = [
        Graphics.COLOR_BLUE,
        Graphics.COLOR_GREEN,
        Graphics.COLOR_YELLOW,
        Graphics.COLOR_RED,
        Graphics.COLOR_ORANGE,
        Graphics.COLOR_PURPLE,
        Graphics.COLOR_WHITE
    ];

    hidden const DAYS_IN_MONTHS = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    hidden const MONTH_NAMES = ["Jan", "Feb", "Mar", "Apr", "May", "Jun",
                                 "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

    // Screen dimensions
    hidden var screenWidth;
    hidden var screenHeight;
    hidden var centerX;
    hidden var centerY;

    // Current page
    var currentPage;

    // Colors
    hidden var accentColor;
    hidden var behindColor;
    hidden var aheadColor;

    function initialize() {
        View.initialize();
        currentPage = PAGE_OVERVIEW;
        screenWidth = 0;
        screenHeight = 0;
        centerX = 0;
        centerY = 0;
        accentColor = Graphics.COLOR_BLUE;
        behindColor = Graphics.COLOR_RED;
        aheadColor = Graphics.COLOR_GREEN;
    }

    function onLayout(dc) {
        screenWidth = dc.getWidth();
        screenHeight = dc.getHeight();
        centerX = screenWidth / 2;
        centerY = screenHeight / 2;
    }

    function onShow() {
        loadColors();
    }

    function nextPage() {
        currentPage = (currentPage + 1) % PAGE_COUNT;
    }

    function previousPage() {
        currentPage = currentPage - 1;
        if (currentPage < 0) {
            currentPage = PAGE_COUNT - 1;
        }
    }

    hidden function loadColors() {
        var accentIdx = getPropertyNum("accentColor", COLOR_BLUE);
        var behindIdx = getPropertyNum("behindColor", COLOR_RED);
        var aheadIdx = getPropertyNum("aheadColor", COLOR_GREEN);

        if (accentIdx >= 0 && accentIdx < COLOR_MAP.size()) {
            accentColor = COLOR_MAP[accentIdx];
        }
        if (behindIdx >= 0 && behindIdx < COLOR_MAP.size()) {
            behindColor = COLOR_MAP[behindIdx];
        }
        if (aheadIdx >= 0 && aheadIdx < COLOR_MAP.size()) {
            aheadColor = COLOR_MAP[aheadIdx];
        }
    }

    function onUpdate(dc) {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        loadColors();

        // Read settings
        var goalType = getPropertyNum("goalType", GOAL_YEARLY);
        var goal = getPropertyNum("goal", 3650000);
        var startingSteps = getPropertyNum("startingSteps", 0);

        if (goal < 1) { goal = 1; }
        if (goal > 50000000) { goal = 50000000; }
        if (startingSteps < 0) { startingSteps = 0; }

        // Get current date
        var now = Gregorian.info(Time.now(), Time.FORMAT_SHORT);
        var year = now.year;
        var month = now.month;
        var day = now.day;

        var isYearly = (goalType == GOAL_YEARLY);
        var isDaily = (goalType == GOAL_DAILY);

        // Update storage accumulation (not needed for daily goals)
        if (!isDaily) {
            updateAccumulation(year, month, day, isYearly);
        }

        // Get today's live step count
        var todaySteps = 0;
        if (Toybox has :ActivityMonitor && ActivityMonitor has :getInfo) {
            var info = ActivityMonitor.getInfo();
            if (info != null && info has :steps && info.steps != null) {
                todaySteps = info.steps;
            }
        }

        // Calculate totals
        var accSteps = 0;
        if (!isDaily) {
            var stored = Storage.getValue("accSteps");
            if (stored != null) { accSteps = stored; }
        }

        var completed;
        if (isDaily) {
            completed = todaySteps;
        } else {
            completed = startingSteps + accSteps + todaySteps;
        }

        var remaining = goal - completed;
        if (remaining < 0) { remaining = 0; }

        var progress = 0;
        if (goal > 0) {
            progress = ((completed.toFloat() / goal.toFloat()) * 100).toNumber();
        }

        // Determine status color (ahead or behind pace)
        var statusColor = getStatusColor(completed, goal, goalType, year, month, day);

        // Calculate pace values for pace page
        var daysRemaining = getDaysRemaining(goalType, year, month, day);
        var stepsRemaining = goal - completed;
        if (stepsRemaining < 0) { stepsRemaining = 0; }

        var requiredPerDay = 0;
        var requiredPerWeek = 0;
        var requiredPerMonth = 0;
        if (daysRemaining > 0) {
            requiredPerDay = (stepsRemaining.toFloat() / daysRemaining).toNumber();
            requiredPerWeek = (requiredPerDay * 7);
            requiredPerMonth = (requiredPerDay * 30);
        }

        // Calculate projected steps based on average
        var projectedSteps = 0;
        if (!isDaily) {
            var dayOfPeriod;
            var totalDays;
            if (isYearly) {
                dayOfPeriod = getDayOfYear(year, month, day);
                totalDays = isLeapYear(year) ? 366 : 365;
            } else {
                dayOfPeriod = day;
                totalDays = getDaysInMonth(year, month);
            }
            if (dayOfPeriod > 0) {
                var avgPerDay = completed.toFloat() / dayOfPeriod;
                projectedSteps = (avgPerDay * totalDays).toNumber();
            }
        }

        // Draw current page
        if (currentPage == PAGE_OVERVIEW) {
            drawOverviewPage(dc, goal, completed, remaining, progress, statusColor);
        } else if (currentPage == PAGE_PACE) {
            drawPacePage(dc, requiredPerDay, requiredPerWeek, requiredPerMonth, daysRemaining, goalType);
        } else {
            drawSettingsPage(dc, goal, goalType, projectedSteps);
        }

        drawPageIndicators(dc);
    }

    // --- Page Drawing Functions (max 6 params each for FR 245M compatibility) ---

    hidden function drawOverviewPage(dc, goal, completed, remaining, progress, statusColor) {
        // Title: goal with label
        var goalStr = Lang.format("$1$ steps", [formatNumber(goal)]);
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(centerX, screenHeight * 12 / 100, Graphics.FONT_XTINY,
            goalStr, Graphics.TEXT_JUSTIFY_CENTER);

        // Progress arc
        var arcRadius = (screenWidth * 38 / 100);
        var arcWidth = (screenWidth * 35 / 1000);
        if (arcWidth < 4) { arcWidth = 4; }
        if (arcWidth > 10) { arcWidth = 10; }

        dc.setPenWidth(arcWidth);

        // Background track
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawArc(centerX, centerY, arcRadius, Graphics.ARC_COUNTER_CLOCKWISE, 135, 45);

        // Filled portion
        if (progress > 0) {
            var fillPct = progress;
            if (fillPct > 100) { fillPct = 100; }
            var endAngle = 135 + (fillPct * 270 / 100);
            if (endAngle >= 360) { endAngle = endAngle - 360; }
            dc.setColor(statusColor, Graphics.COLOR_TRANSPARENT);
            dc.drawArc(centerX, centerY, arcRadius, Graphics.ARC_COUNTER_CLOCKWISE, 135, endAngle);
        }

        dc.setPenWidth(1);

        // Center: completed steps (large number)
        var completedStr = formatNumber(completed);
        var numFont = Graphics.FONT_NUMBER_MEDIUM;
        if (completed >= 1000) {
            numFont = Graphics.FONT_NUMBER_MILD;
        }

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var numFontH = dc.getFontHeight(numFont);
        var labelFontH = dc.getFontHeight(Graphics.FONT_XTINY);

        var blockHeight = numFontH + labelFontH + labelFontH + labelFontH;
        var startY = centerY - (blockHeight / 2);

        dc.drawText(centerX, startY, numFont,
            completedStr, Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(centerX, startY + numFontH, Graphics.FONT_XTINY,
            "steps done", Graphics.TEXT_JUSTIFY_CENTER);

        // Remaining
        dc.setColor(accentColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(centerX, startY + numFontH + labelFontH + 4, Graphics.FONT_SMALL,
            formatNumber(remaining), Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(centerX, startY + numFontH + labelFontH + 4 + dc.getFontHeight(Graphics.FONT_SMALL), Graphics.FONT_XTINY,
            "remaining", Graphics.TEXT_JUSTIFY_CENTER);
    }

    hidden function drawPacePage(dc, requiredPerDay, requiredPerWeek, requiredPerMonth, daysRemaining, goalType) {
        // Title
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(centerX, screenHeight * 12 / 100, Graphics.FONT_XTINY,
            "Required Pace", Graphics.TEXT_JUSTIFY_CENTER);

        var tinyH = dc.getFontHeight(Graphics.FONT_XTINY);
        var smallH = dc.getFontHeight(Graphics.FONT_SMALL);
        var rowHeight = tinyH + smallH + 2;

        if (goalType == GOAL_DAILY) {
            // Daily goals don't have pace info
            dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(centerX, centerY - smallH, Graphics.FONT_SMALL,
                "Daily Goal", Graphics.TEXT_JUSTIFY_CENTER);
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(centerX, centerY + 4, Graphics.FONT_XTINY,
                "Resets each day", Graphics.TEXT_JUSTIFY_CENTER);
            return;
        }

        var isMonthly = (goalType == GOAL_MONTHLY);
        var numRows = isMonthly ? 2 : 3;
        var startY = centerY - (rowHeight * numRows / 2);

        // Per day
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(centerX, startY, Graphics.FONT_XTINY,
            "steps / day", Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(accentColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(centerX, startY + tinyH, Graphics.FONT_SMALL,
            formatNumber(requiredPerDay), Graphics.TEXT_JUSTIFY_CENTER);

        // Per week
        var y2 = startY + rowHeight;
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(centerX, y2, Graphics.FONT_XTINY,
            "steps / week", Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(accentColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(centerX, y2 + tinyH, Graphics.FONT_SMALL,
            formatNumber(requiredPerWeek), Graphics.TEXT_JUSTIFY_CENTER);

        // Per month (yearly goals only)
        if (!isMonthly) {
            var y3 = startY + rowHeight * 2;
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(centerX, y3, Graphics.FONT_XTINY,
                "steps / month", Graphics.TEXT_JUSTIFY_CENTER);
            dc.setColor(accentColor, Graphics.COLOR_TRANSPARENT);
            dc.drawText(centerX, y3 + tinyH, Graphics.FONT_SMALL,
                formatNumber(requiredPerMonth), Graphics.TEXT_JUSTIFY_CENTER);
        }

        // Days remaining
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(centerX, screenHeight * 85 / 100 - tinyH, Graphics.FONT_XTINY,
            Lang.format("$1$ days left", [daysRemaining]),
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    hidden function drawSettingsPage(dc, goal, goalType, projectedSteps) {
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(centerX, screenHeight * 12 / 100, Graphics.FONT_XTINY,
            "Settings", Graphics.TEXT_JUSTIFY_CENTER);

        var tinyH = dc.getFontHeight(Graphics.FONT_XTINY);
        var smallH = dc.getFontHeight(Graphics.FONT_SMALL);
        var showProjection = (goalType != GOAL_DAILY);

        var startY = centerY - (smallH + tinyH) * 3 / 2;

        // Goal type
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(centerX, startY, Graphics.FONT_XTINY,
            "Goal Type", Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        var typeStr = "Yearly";
        if (goalType == GOAL_MONTHLY) { typeStr = "Monthly"; }
        if (goalType == GOAL_DAILY) { typeStr = "Daily"; }
        dc.drawText(centerX, startY + tinyH, Graphics.FONT_SMALL,
            typeStr, Graphics.TEXT_JUSTIFY_CENTER);

        // Goal amount
        var y2 = startY + tinyH + smallH + 8;
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(centerX, y2, Graphics.FONT_XTINY,
            "Step Goal", Graphics.TEXT_JUSTIFY_CENTER);
        dc.setColor(accentColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(centerX, y2 + tinyH, Graphics.FONT_SMALL,
            formatNumber(goal), Graphics.TEXT_JUSTIFY_CENTER);

        // Projected steps based on average (non-daily only)
        if (showProjection) {
            var y3 = y2 + tinyH + smallH + 8;
            dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            dc.drawText(centerX, y3, Graphics.FONT_XTINY,
                "Projected", Graphics.TEXT_JUSTIFY_CENTER);
            var projColor = (projectedSteps >= goal) ? aheadColor : behindColor;
            dc.setColor(projColor, Graphics.COLOR_TRANSPARENT);
            dc.drawText(centerX, y3 + tinyH, Graphics.FONT_SMALL,
                formatNumber(projectedSteps), Graphics.TEXT_JUSTIFY_CENTER);
        }

        // Edit hint
        dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(centerX, screenHeight * 82 / 100, Graphics.FONT_XTINY,
            "Edit in Garmin Connect",
            Graphics.TEXT_JUSTIFY_CENTER);
    }

    hidden function drawPageIndicators(dc) {
        var dotY = screenHeight * 96 / 100;
        var dotSpacing = 12;
        var startX = centerX - ((PAGE_COUNT - 1) * dotSpacing / 2);

        for (var i = 0; i < PAGE_COUNT; i++) {
            var dotX = startX + (i * dotSpacing);
            if (i == currentPage) {
                dc.setColor(accentColor, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(dotX, dotY, 3);
            } else {
                dc.setColor(Graphics.COLOR_DK_GRAY, Graphics.COLOR_TRANSPARENT);
                dc.fillCircle(dotX, dotY, 2);
            }
        }
    }

    // --- Data Accumulation ---

    hidden function updateAccumulation(year, month, day, isYearly) {
        var accSteps = Storage.getValue("accSteps");
        var lastYear = Storage.getValue("lastYear");
        var lastMonth = Storage.getValue("lastMonth");
        var lastDay = Storage.getValue("lastDay");
        var lastDaySteps = Storage.getValue("lastDaySteps");

        if (accSteps == null) { accSteps = 0; }
        if (lastDaySteps == null) { lastDaySteps = 0; }

        // Check for period rollover
        var periodRollover = false;
        if (isYearly && lastYear != null && lastYear != year) {
            accSteps = 0;
            lastDaySteps = 0;
            periodRollover = true;
        } else if (!isYearly && lastMonth != null &&
                   (lastMonth != month || (lastYear != null && lastYear != year))) {
            accSteps = 0;
            lastDaySteps = 0;
            periodRollover = true;
        }

        // Check for day change
        if (lastDay != null && lastDay != day) {
            // Add the last recorded day's steps
            accSteps = accSteps + lastDaySteps;

            // Recover steps from any days missed between views
            // using ActivityMonitor history (up to 7 days)
            accSteps = accSteps + recoverMissedSteps(
                year, month, day, isYearly, periodRollover);

            lastDaySteps = 0;
        }

        // Get today's live steps
        var todaySteps = 0;
        if (Toybox has :ActivityMonitor && ActivityMonitor has :getInfo) {
            var info = ActivityMonitor.getInfo();
            if (info != null && info has :steps && info.steps != null) {
                todaySteps = info.steps;
            }
        }
        lastDaySteps = todaySteps;

        // Save to storage
        Storage.setValue("accSteps", accSteps);
        Storage.setValue("lastYear", year);
        Storage.setValue("lastMonth", month);
        Storage.setValue("lastDay", day);
        Storage.setValue("lastDaySteps", lastDaySteps);
    }

    // Recover step counts for days between the last widget view
    // and today using ActivityMonitor.getHistory() (up to 7 days).
    hidden function recoverMissedSteps(year, month, day, isYearly, periodRollover) {
        if (!(Toybox has :ActivityMonitor) ||
            !(ActivityMonitor has :getHistory)) {
            return 0;
        }

        var prevYear = Storage.getValue("lastYear");
        var prevMonth = Storage.getValue("lastMonth");
        var prevDay = Storage.getValue("lastDay");

        var missedSteps = 0;

        try {
            var history = ActivityMonitor.getHistory();
            if (history == null) {
                return 0;
            }

            for (var i = 0; i < history.size(); i++) {
                var entry = history[i];
                if (entry == null) { continue; }
                if (!(entry has :steps) || entry.steps == null) { continue; }
                if (!(entry has :startOfDay) || entry.startOfDay == null) {
                    continue;
                }

                var eInfo = Gregorian.info(
                    entry.startOfDay, Time.FORMAT_SHORT);
                var eYear = eInfo.year;
                var eMonth = eInfo.month;
                var eDay = eInfo.day;

                // Skip today (handled by live todaySteps)
                if (eYear == year && eMonth == month && eDay == day) {
                    continue;
                }

                // Skip days outside current goal period
                if (isYearly && eYear != year) {
                    continue;
                }
                if (!isYearly && (eMonth != month || eYear != year)) {
                    continue;
                }

                // Skip days already counted (on or before last update)
                if (!periodRollover && prevDay != null &&
                    prevMonth != null && prevYear != null) {
                    if (eYear < prevYear ||
                        (eYear == prevYear && eMonth < prevMonth) ||
                        (eYear == prevYear && eMonth == prevMonth &&
                         eDay <= prevDay)) {
                        continue;
                    }
                }

                missedSteps = missedSteps + entry.steps;
            }
        } catch (e) {
            return 0;
        }

        return missedSteps;
    }

    // --- Status Color (ahead/behind pace) ---

    hidden function getStatusColor(completed, goal, goalType, year, month, day) {
        if (goalType == GOAL_DAILY) {
            // For daily, just compare to goal directly
            if (completed >= goal) { return aheadColor; }
            return behindColor;
        }

        var dayOfPeriod;
        var totalDays;

        if (goalType == GOAL_YEARLY) {
            dayOfPeriod = getDayOfYear(year, month, day);
            totalDays = isLeapYear(year) ? 366 : 365;
        } else {
            dayOfPeriod = day;
            totalDays = getDaysInMonth(year, month);
        }

        var expectedProgress = (goal.toFloat() * dayOfPeriod / totalDays).toNumber();

        if (completed >= expectedProgress) {
            return aheadColor;
        }
        return behindColor;
    }

    // --- Days Remaining ---

    hidden function getDaysRemaining(goalType, year, month, day) {
        if (goalType == GOAL_DAILY) {
            return 1;
        }
        if (goalType == GOAL_YEARLY) {
            var totalDays = isLeapYear(year) ? 366 : 365;
            return totalDays - getDayOfYear(year, month, day);
        }
        // Monthly
        return getDaysInMonth(year, month) - day;
    }

    // --- Helper Functions ---

    hidden function formatNumber(num) {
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

    hidden function isLeapYear(year) {
        return (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0);
    }

    hidden function getDayOfYear(year, month, day) {
        var total = 0;
        for (var i = 0; i < month - 1; i++) {
            total = total + DAYS_IN_MONTHS[i];
        }
        if (month > 2 && isLeapYear(year)) {
            total = total + 1;
        }
        total = total + day;
        return total;
    }

    hidden function getDaysInMonth(year, month) {
        if (month < 1 || month > 12) { return 30; }
        var days = DAYS_IN_MONTHS[month - 1];
        if (month == 2 && isLeapYear(year)) {
            days = days + 1;
        }
        return days;
    }
}
