using Toybox.Application;
using Toybox.WatchUi;

class StepGoalApp extends Application.AppBase {
    function initialize() {
        AppBase.initialize();
    }

    function getInitialView() {
        var view = new StepGoalView();
        var delegate = new StepGoalDelegate();
        delegate.setView(view);
        return [view, delegate];
    }

    function getGlanceView() {
        if (WatchUi has :GlanceView) {
            return [new StepGoalGlanceView()];
        }
        return null;
    }

    function onSettingsChanged() {
        WatchUi.requestUpdate();
    }
}
