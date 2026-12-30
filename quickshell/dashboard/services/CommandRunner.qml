pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

QtObject {
    signal commandExecuted()

    function run(cmd) {
        Quickshell.execDetached(["sh", "-c", cmd]);
        commandExecuted();
    }
}
