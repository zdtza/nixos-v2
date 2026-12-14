{
  config,
  lib,
  pkgs,
  ...
}:

# Weekly unattended update: refreshes the flake inputs and switches to the result, uncommitted
# changes included. Runs as a system service, so there's no password prompt; the flake update and
# build run as the checkout's owner, so root never writes to or reads from the git repo.
let
  cfg = config.autoUpdate;
  home = config.users.users.${cfg.user}.home;
  flake = "${home}/.src/nixos";
  host = config.networking.hostName;
in
{
  options.autoUpdate = {
    user = lib.mkOption {
      type = lib.types.str;
      description = "Owner of the flake checkout at ~/.src/nixos; their bar shows the outcome.";
    };

    dates = lib.mkOption {
      type = lib.types.str;
      default = "Sun 03:00";
      description = "systemd OnCalendar expression for when the update runs.";
    };
  };

  config = {
    systemd.services.nixos-auto-update = {
      description = "Update flake inputs and switch to the new system";
      wants = [ "network-online.target" ];
      after = [ "network-online.target" ];
      # A rebuild drains the battery; on battery it is skipped until the next scheduled run.
      unitConfig.ConditionACPower = true;
      restartIfChanged = false;
      serviceConfig = {
        Type = "oneshot";
        Nice = 10;
        IOSchedulingClass = "idle";
      };
      path = [
        config.nix.package
        pkgs.util-linux
        pkgs.coreutils
        pkgs.gnugrep
      ];
      script = ''
        as_user() { runuser -u ${cfg.user} -- env HOME=${home} "$@"; }

        # Shows the outcome as the update icon in the user's bar (red on failure), through the `task` script
        # (modules/home/tasks.nix); opening it shows this run's log. Needs a session running.
        report() {
          local runtime
          runtime="/run/user/$(id -u ${cfg.user})"
          [ -d "$runtime" ] || return 0
          as_user env XDG_RUNTIME_DIR="$runtime" \
            PATH="/etc/profiles/per-user/${cfg.user}/bin:/run/current-system/sw/bin" \
            task mark update "$1" || true
        }

        fail() {
          echo "$1" >&2
          report failed
          exit 1
        }

        as_user nix flake update --flake ${flake} --option warn-dirty false ||
          fail "Updating the flake inputs failed"

        # What nixos-rebuild switch does, minus evaluating the flake as root.
        system=$(as_user nix build --no-link --print-out-paths --option warn-dirty false \
          "${flake}#nixosConfigurations.${host}.config.system.build.toplevel") ||
          fail "Building the system failed"
        nix-env --profile /nix/var/nix/profiles/system --set "$system" ||
          fail "Setting the system profile failed"
        "$system/bin/switch-to-configuration" switch ||
          fail "Switching to the new system failed"

        generation=$(readlink /nix/var/nix/profiles/system | grep -o '[0-9]\+' || true)
        echo "Generation $generation is active"
        report success
      '';
    };

    # The timer goes through this, so a manual `systemctl start nixos-auto-update` always runs.
    # A timer missed while asleep still fires on wake, so this drops runs that start over an hour
    # after their scheduled time; the next one is a week later.
    systemd.services.nixos-auto-update-scheduled = {
      description = "Start the scheduled update if it is still on time";
      path = [
        pkgs.systemd
        pkgs.coreutils
        pkgs.gnugrep
      ];
      serviceConfig.Type = "oneshot";
      script = ''
        now=$(date +%s)
        due=$(systemd-analyze calendar --base-time="@$((now - 3600))" ${lib.escapeShellArg cfg.dates} |
          grep -oP '\(in UTC\): \K.*')
        if [ "$(date -d "$due" +%s)" -gt "$now" ]; then
          echo "Missed the scheduled time (asleep or off); waiting for the next one."
          exit 0
        fi
        systemctl start --no-block nixos-auto-update.service
      '';
    };

    systemd.timers.nixos-auto-update = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = cfg.dates;
        Unit = "nixos-auto-update-scheduled.service";
        # Off at that time: skip it rather than catching up at the next boot.
        Persistent = false;
        RandomizedDelaySec = "10min";
      };
    };
  };
}
