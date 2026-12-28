//@ pragma UseQApplication
import QtQuick
import Quickshell
import Quickshell.Io

ShellRoot {
    settings.watchFiles: false

    Variants {
        model: Quickshell.screens
        Scope {
            id: scope
            required property var modelData
            Wallpaper { screen: scope.modelData }
            Bar { screen: scope.modelData }
        }
    }

    Panels {}
    readonly property var displays: Displays
    Toasts {}
    Osd {}
    Lock { id: lock }

    IpcHandler {
        target: "shell"

        function toggle(name: string): void { Ui.toggle(name); }
        function page(name: string): void { Ui.toggle("day", name); }
        function search(text: string): void { Ui.open("launcher"); Ui.query = text; }
        function lock(): void { lock.engage(); }
        function locked(): bool { return lock.secure; }
        function brightness(): void { System.readBrightness(true); }
        function bar(): void { Ui.saved.island = !Ui.saved.island; }
        function record(): void { Tools.record(); }
        function menu(prompt: string, dir: string): void {
            if (Ui.menu)
                Ui.answer("");
            Ui.menu = { prompt, dir };
            if (Ui.locked)
                Ui.answer("");
            else
                Ui.open("launcher");
        }
    }
}
