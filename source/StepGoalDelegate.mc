using Toybox.WatchUi;
using Toybox.Lang;

class StepGoalDelegate extends WatchUi.BehaviorDelegate {
    hidden var mView;

    function initialize() {
        BehaviorDelegate.initialize();
        mView = null;
    }

    function setView(view) {
        mView = view;
    }

    function onNextPage() {
        if (mView != null) {
            mView.nextPage();
            WatchUi.requestUpdate();
        }
        return true;
    }

    function onPreviousPage() {
        if (mView != null) {
            mView.previousPage();
            WatchUi.requestUpdate();
        }
        return true;
    }

    function onSelect() {
        if (mView != null) {
            mView.nextPage();
            WatchUi.requestUpdate();
        }
        return true;
    }

    function onBack() {
        WatchUi.popView(WatchUi.SLIDE_RIGHT);
        return true;
    }

    function onSwipe(swipeEvent) {
        var dir = swipeEvent.getDirection();
        if (dir == WatchUi.SWIPE_LEFT || dir == WatchUi.SWIPE_UP) {
            onNextPage();
        } else if (dir == WatchUi.SWIPE_RIGHT || dir == WatchUi.SWIPE_DOWN) {
            onPreviousPage();
        }
        return true;
    }

    function onTap(clickEvent) {
        if (mView != null) {
            mView.nextPage();
            WatchUi.requestUpdate();
        }
        return true;
    }
}
