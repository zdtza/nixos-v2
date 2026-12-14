pragma Singleton

// Background NixOS rebuild and update jobs started from the launcher by the
// `task` script (modules/home/tasks.nix), shown in the bar while
// they run. The script's state files are the source of truth; it pings the
// `tasks` IPC target whenever one changes.
import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    // Bar order, with each task's icon, which its launcher entry (desktopId) shows too.
    readonly property var tasks: [
        { name: "rebuild", icon: "󰜉", desktopId: "nixos-rebuild" },
        { name: "update", icon: "", desktopId: "nixos-update" }
    ]

    // Task name -> "running", "success" or "failed"; missing when not shown.
    property var states: ({})

    function stateOf(name: string): string {
        return states[name] ?? "";
    }

    // Opens the task's terminal; closing it leaves a running job going.
    function open(name: string): void {
        Quickshell.execDetached(["task", "open", name]);
    }

    // Clears a finished task from the bar, along with its terminal.
    function dismiss(name: string): void {
        Quickshell.execDetached(["task", "dismiss", name]);
    }

    function refresh(): void {
        if (listProcess.running)
            refreshAgain = true;
        else
            listProcess.running = true;
    }

    property bool refreshAgain: false

    Process {
        id: listProcess
        command: ["task", "list"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                const next = {};
                for (const line of text.split("\n")) {
                    const parts = line.trim().split(" ");
                    if (parts.length === 2)
                        next[parts[0]] = parts[1];
                }
                root.states = next;
            }
        }

        onExited: {
            if (root.refreshAgain) {
                root.refreshAgain = false;
                running = true;
            }
        }
    }

    IpcHandler {
        target: "tasks"

        function refresh(): void {
            root.refresh();
        }
    }
}
