{ config, pkgs, ... }:

let
  target = "graphical-session.target";

  # Started by Quickshell on the session's first unlock (LockScreen.qml). Autologin leaves the login keyring
  # locked until the lock screen's PAM check unlocks it, so apps that read secrets at launch wait for this;
  # started earlier, they hit the locked keyring and pop a separate unlock prompt.
  unlockedTarget = "session-unlocked.target";

  # Started with the graphical session and restarted if it crashes.
  sessionService =
    {
      description,
      exec,
      after ? [ ],
      environment ? [ ],
      wantedBy ? target,
    }:
    {
      Unit = {
        Description = description;
        PartOf = [ target ];
        After = [ wantedBy ] ++ after;
      };
      Service = {
        ExecStart = exec;
        Environment = environment;
        Restart = "on-failure";
        RestartSec = 2;
      };
      Install.WantedBy = [ wantedBy ];
    };
in
{
  systemd.user.targets.session-unlocked.Unit = {
    Description = "Graphical session unlocked once";
    PartOf = [ target ];
    After = [ target ];
  };

  systemd.user.services = {
    quickshell = sessionService {
      description = "Quickshell desktop shell";
      exec = "${pkgs.quickshell}/bin/quickshell";
      # Pass the system time zone to Quickshell.
      environment = [ "TZDIR=${config.home.sessionVariables.TZDIR}" ];
    };

    # Reads ~/.config/hypr/hypridle.conf (modules/home/hypridle.nix).
    hypridle = sessionService {
      description = "Hyprland idle manager";
      exec = "${pkgs.hypridle}/bin/hypridle";
    };

    # Start with a neutral transform; quickshell controls the night-light temperature over Hyprland IPC.
    hyprsunset = sessionService {
      description = "Hyprland blue-light filter";
      exec = "${pkgs.hyprsunset}/bin/hyprsunset --identity";
    };

    # Reads ~/.config/voxtype/config.toml (modules/home/voxtype.nix).
    voxtype = sessionService {
      description = "Voxtype voice-to-text daemon";
      exec = "${pkgs.voxtype-vulkan}/bin/voxtype daemon";
      after = [
        "pipewire.service"
        "pipewire-pulse.service"
      ];
    };

    # Binary comes from the host's system-level programs._1password-gui. --silent starts it in the tray.
    "1password" = sessionService {
      description = "1Password";
      exec = "/run/current-system/sw/bin/1password --silent";
      wantedBy = unlockedTarget;
    };

    # Binary comes from the host's systemPackages. Replaces Bitwarden's own "start on login" entry, which runs
    # before the keyring is unlocked; keep that setting off so it doesn't recreate ~/.config/autostart/bitwarden.desktop.
    bitwarden = sessionService {
      description = "Bitwarden";
      exec = "/run/current-system/sw/bin/bitwarden --autostart";
      wantedBy = unlockedTarget;
    };

    # Caffeine marker: hypridle skips its idle suspend while this is active (modules/home/hypridle.nix).
    # Display power-off and lid handling are unaffected. Quickshell starts and stops it.
    stay-awake = {
      Unit = {
        Description = "Skip idle suspend while caffeine mode is enabled";
        PartOf = [ target ];
        After = [ target ];
      };
      Service = {
        ExecStart = "${pkgs.coreutils}/bin/sleep infinity";
        KillMode = "control-group";
      };
    };
  };
}
