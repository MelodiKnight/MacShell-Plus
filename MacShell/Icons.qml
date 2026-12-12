pragma Singleton
pragma ComponentBehavior: Bound
// Icons — live icon-theme switching for MacShell (local addition, the same idea as end4-pC's SystemAppearance.iconPath).
//
// Qt reads the icon theme once, when the shell starts, so Quickshell.iconPath() keeps answering from that theme.
// Icons.path(name, fallback) is a drop-in for Quickshell.iconPath(name, fallback):
//   * while the chosen theme (Settings > Icons & Cursor, ~/.config/macshell/theme.json) is the one the shell started with,
//     it simply asks Quickshell.iconPath();
//   * after a switch it resolves the names in the new theme's own folders (`macshell-theme resolve`, batched, cached), and bumps
//     `rev`: every binding that called Icons.path() re-evaluates, so the Dock, Spotlight, menus... change without a restart.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // the theme Qt was given at start-up (macshell-start exports QS_ICON_THEME from ~/.config/macshell/env)
    readonly property string startupTheme: Quickshell.env("QS_ICON_THEME") || ""
    property string theme: startupTheme
    property int rev: 0
    property int packRev: -1
    property var resolved: ({})                // theme -> { name: path or "" }
    readonly property var queue: ({ names: [] })
    readonly property string tool: Quickshell.env("HOME") + "/.local/bin/macshell-theme"

    property bool packChanged: false
    readonly property bool useQt: theme === "" || (theme === startupTheme && !packChanged)

    function path(name, fallback) {
        void root.rev;
        if (root.useQt || !name || name.charAt(0) === "/" || name.indexOf("file:") === 0 || name.indexOf("image:") === 0)
            return fallback === undefined ? Quickshell.iconPath(name) : Quickshell.iconPath(name, fallback);
        var t = root.resolved[root.theme];
        if (t && (name in t)) {
            if (t[name] !== "") return "file://" + t[name];
            if (fallback === true) return "";
            if (typeof fallback === "string" && fallback !== "") return root.path(fallback, true) || Quickshell.iconPath(name, fallback);
            return fallback === undefined ? Quickshell.iconPath(name) : Quickshell.iconPath(name, fallback);
        }
        root.want(name);
        if (typeof fallback === "string" && fallback !== "") root.want(fallback);
        // until the answer is in, the old theme's icon stands in (it is swapped the moment the new one is known)
        return fallback === undefined ? Quickshell.iconPath(name) : Quickshell.iconPath(name, fallback);
    }

    function want(name) {
        if (root.queue.names.indexOf(name) >= 0) return;
        root.queue.names.push(name);
        batchT.restart();
    }
    Timer { id: batchT; interval: 30; onTriggered: root.resolveNext() }
    function resolveNext() {
        if (resolver.running || root.queue.names.length === 0) return;
        resolver.forTheme = root.theme;
        resolver.names = root.queue.names.splice(0);
        resolver.command = [root.tool, "resolve", resolver.forTheme].concat(resolver.names);
        resolver.running = true;
    }
    Process {
        id: resolver
        property string forTheme: ""
        property var names: []
        stdout: StdioCollector { id: resolverOut }
        onExited: (code, status) => {
            try {
                var found = JSON.parse(resolverOut.text);
                var all = Object.assign({}, root.resolved);
                all[resolver.forTheme] = Object.assign({}, all[resolver.forTheme] || {}, found);
                root.resolved = all;
                root.rev++;
            } catch (e) {
                console.log("[icons] resolve failed:", code, e);
            }
            if (root.queue.names.length > 0) batchT.restart();
        }
    }

    // follow the choice made in Settings (written by macshell-theme)
    FileView {
        path: Quickshell.env("HOME") + "/.config/macshell/theme.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                var o = JSON.parse(text());
                // the custom pack was rebuilt under the same name: forget what was looked up in it
                var pr = o.packRev || 0;
                if (pr !== root.packRev) { if (root.packRev >= 0) root.packChanged = true; root.packRev = pr; root.resolved = ({}); root.rev++; }
                if (o.icons && o.icons !== root.theme) { root.theme = o.icons; root.rev++; }
            } catch (e) { }
        }
    }
}
