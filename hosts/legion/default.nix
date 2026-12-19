{ ... }:

let
  # this host's one user (users/zdtza.nix), passed to the feature modules below.
  user = "zdtza";
  # Select the system and Home Manager theme in one place.
  themeName = "tokyo-night";

  localHosts = [
    "management-local.pmis.servicesseta.org.za"
    "partner-local.pmis.servicesseta.org.za"
    "learner-local.pmis.servicesseta.org.za"
    "local.scrubbill.net"
    "api.local.scrubbill.net"
  ];

in
{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ../../users/zdtza.nix

    # feature modules this host uses.
    ../../modules/core.nix
    ../../modules/laptop.nix
    ../../modules/windows.nix
    ../../modules/sql-server.nix
    ../../modules/jellyfin.nix
    ../../modules/react-native.nix
    ../../modules/auto-update.nix
  ];

  gpu = "nvidia";

  # The NVMe that used to hold Windows 11, reformatted as spare storage.
  # nofail: a missing or unformatted drive must not stop boot.
  # Owned by the user via a one-time chown, which lives on the filesystem itself.
  fileSystems."/data" = {
    device = "/dev/disk/by-uuid/5bc12a8b-d5eb-43af-a6bc-71ae38764150";
    fsType = "btrfs";
    options = [ "compress=zstd" "noatime" "nofail" ];
  };

  windows.user = user;

  sqlServer.user = user;

  jellyfin = {
    inherit user;
    # Lives on the /data drive, not in /home.
    mediaPath = "/data/media";
    # Server only at boot; the web UI still opens only from the desktop entry.
    autoStart = true;
  };

  reactNative.user = user;

  autoUpdate.user = user;

  # System-wide git: rebuilds run as root (via pkexec) with a clean PATH, and Nix needs
  # the git binary to fetch git+https flake inputs like hyprland-preview-share-picker.
  programs.git.enable = true;

  wayland-desktop = {
    # Quickshell locks the session immediately after autologin.
    autoLoginUser = user;
    themeName = themeName;
  };

  home-manager.users.${user}.home.stateVersion = "26.05";

  # time zone.
  time.timeZone = "Africa/Johannesburg";

  # locale.
  i18n.defaultLocale = "en_ZA.UTF-8";

  programs = {
    # local file sharing; also opens its firewall ports.
    localsend.enable = true;

    # Also sets up 32-bit graphics and controller udev rules.
    steam.enable = true;
  };

  security = {
    # Unlock the login keyring with the Quickshell session password.
    pam.services.quickshell.enableGnomeKeyring = true;

    # Local mkcert CA; refresh this file if the host's CA rotates.
    pki.certificateFiles = [ ./rootCA.pem ];
  };

  networking = {
    hostName = "legion";

    # Avoid 127.0.0.1: resolved adds ::1 for localhost aliases, causing Node dev servers to bind IPv6-only while Firefox tries IPv4.
    hosts = {
      "127.0.0.3" = localHosts;
    };
  };

  system.stateVersion = "26.05";
}
