{ pkgs, ... }:

# NixOS rebuild and flake update as background jobs, started from the
# launcher. Each runs in its own detached tmux session, so the terminal that
# shows it can be closed and reopened from the bar (Quickshell's
# TaskService) without stopping the job. There are no notifications: once a
# job ends its bar icon turns green or red and stays until it is cleared, by
# right-clicking it or by closing its terminal.
let
  # Status line off: the session should look like a plain terminal.
  tmuxConf = pkgs.writeText "tasks-tmux.conf" ''
    set -g status off
    set -g mouse on
    set -g history-limit 50000
    # Should the script die, its output stays readable instead of taking the
    # session with it; dismissing still kills it.
    set -g remain-on-exit on
    set -g default-terminal "tmux-256color"
  '';

  nixosTask = pkgs.writeShellApplication {
    name = "task";
    runtimeInputs = [
      pkgs.tmux
      pkgs.kitty
      pkgs.jq
      pkgs.coreutils
    ];
    text = ''
      # Each task's state file holds "running", "success" or "failed" and is
      # removed once dismissed. Quickshell reads them via `task list`.
      state_dir="''${XDG_RUNTIME_DIR:-/tmp}/tasks"
      mkdir -p "$state_dir"
      tmux_cmd=(tmux -L tasks -f ${tmuxConf})

      usage() {
        echo "usage: task start|open|dismiss <rebuild|update> | mark update <success|failed> | list" >&2
        exit 2
      }

      check_name() {
        case "$1" in
          rebuild | update) ;;
          *) usage ;;
        esac
      }

      state() { cat "$state_dir/$1" 2>/dev/null || true; }

      # Tells Quickshell to reread the states; harmless when it is not running.
      notify_bar() { qs ipc call tasks refresh >/dev/null 2>&1 || true; }

      set_state() {
        echo "$2" >"$state_dir/$1"
        notify_bar
      }

      # Clears the state before killing the session, so an attached terminal
      # closing with it finds nothing left to dismiss.
      dismiss() {
        rm -f "$state_dir/$1"
        notify_bar
        "''${tmux_cmd[@]}" kill-session -t "=$1" 2>/dev/null || true
      }

      title_of() {
        if [ "$1" = update ]; then echo "NixOS update"; else echo "NixOS rebuild"; fi
      }

      # Focuses the task's terminal when one is already open.
      focus_terminal() {
        local address
        address=$(hyprctl clients -j |
          jq -r --arg class "task-$1" 'first(.[] | select(.class == $class) | .address) // empty')
        [ -n "$address" ] && hyprctl dispatch focuswindow "address:$address" >/dev/null
      }

      open() {
        focus_terminal "$1" && return 0
        if "''${tmux_cmd[@]}" has-session -t "=$1" 2>/dev/null; then
          # Closing kitty only detaches tmux; the job carries on.
          kitty --class "task-$1" --title "$(title_of "$1")" \
            "''${tmux_cmd[@]}" attach-session -t "=$1" || true
        elif [ "$1" = update ] && [ -n "$(state "$1")" ]; then
          # Marked by the scheduled update (modules/auto-update.nix), which
          # has no session: show its last run's log instead.
          kitty --class "task-$1" --title "Scheduled NixOS update" \
            journalctl --unit=nixos-auto-update.service -I -e || true
        else
          # Nothing left to show (its session is gone): just clear it.
          [ "$(state "$1")" != running ] && dismiss "$1"
          return 0
        fi
        # Closed after the job finished: it has been seen, so drop it from the bar.
        if [ "$(state "$1")" != running ]; then
          dismiss "$1"
        fi
      }

      start() {
        if [ "$(state "$1")" = running ]; then
          open "$1"
          return
        fi
        dismiss "$1"
        set_state "$1" running
        # A scope of its own keeps the tmux server alive across Quickshell
        # restarts and outside the launching app's cgroup.
        if ! systemd-run --user --scope --quiet --collect --unit="task-$1-$(date +%s)" \
          "''${tmux_cmd[@]}" new-session -d -s "$1" -x 200 -y 50 "$0" _run "$1"; then
          dismiss "$1"
          exit 1
        fi
      }

      # The scheduled update reports its outcome here, to show in the bar like
      # a launched one. A launched update already running wins.
      mark() {
        [ "$(state "$1")" = running ] && return 0
        dismiss "$1"
        set_state "$1" "$2"
      }

      # Runs inside the tmux session. Either way the pane stays, so the output
      # can still be read; dismissing kills it.
      run() {
        local fn=rb
        [ "$1" = update ] && fn=up
        if fish -c "$fn"; then
          set_state "$1" success
          printf '\n\e[32mDone.\e[0m Close this window to clear it from the bar.\n'
        else
          set_state "$1" failed
          printf '\n\e[31mFailed.\e[0m Close this window to clear it from the bar.\n'
        fi
        exec sleep infinity
      }

      case "''${1:-}" in
        list)
          for file in "$state_dir"/*; do
            [ -f "$file" ] && echo "$(basename "$file") $(cat "$file")"
          done
          exit 0
          ;;
        start | open | _run)
          [ $# -eq 2 ] || usage
          check_name "$2"
          case "$1" in
            start) start "$2" ;;
            open) open "$2" ;;
            _run) run "$2" ;;
          esac
          ;;
        dismiss)
          [ $# -eq 2 ] || usage
          check_name "$2"
          dismiss "$2"
          ;;
        mark)
          [ $# -eq 3 ] && [ "$2" = update ] || usage
          case "$3" in
            success | failed) mark "$2" "$3" ;;
            *) usage ;;
          esac
          ;;
        *) usage ;;
      esac
    '';
  };
in
{
  home.packages = [ nixosTask ];

  xdg.desktopEntries = {
    nixos-rebuild = {
      name = "Rebuild";
      comment = "Rebuild and switch to the system configuration in the background";
      exec = "task start rebuild";
      icon = "nix-snowflake";
      # X-Windowless: no window opens, so the Quickshell launcher shows no
      # launching spinner for it.
      categories = [
        "System"
        "X-Windowless"
      ];
    };

    nixos-update = {
      name = "Update";
      comment = "Update the flake inputs and rebuild in the background";
      exec = "task start update";
      icon = "system-software-update";
      # X-Windowless: no window opens, so the Quickshell launcher shows no
      # launching spinner for it.
      categories = [
        "System"
        "X-Windowless"
      ];
    };
  };
}
