# The zdtza account: login user, its apps, and its Home Manager environment.
# Hosts import this and pass the same name to feature modules (windows.user etc.).
{
  config,
  lib,
  pkgs,
  ...
}:
let
  user = "zdtza";
in
{
  users.users.${user} = {
    isNormalUser = true;
    description = "Connor du Toit";
    shell = pkgs.fish;
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
      "audio"
      "onepassword"
      "onepassword-cli"
      "kvm"
    ];
  };

  programs = {
    _1password.enable = true;
    _1password-gui = {
      enable = true;
      polkitPolicyOwners = [ user ];
    };
  };

  # Desktop apps and CLI tools, plus the settings specific apps need.
  environment.systemPackages = with pkgs; [
    nautilus # file manager
    firefox # web browser
    qbittorrent # torrent client
    eza # better ls
    brightnessctl # adjust screen brightness
    vscode # code editor
    claude-code # AI code assistant
    wl-clipboard # clipboard manager
    hyprpicker # color picker
    bluetui # bluetooth manager
    pi-coding-agent # AI coding assistant
    wiremix # audio mixer
    chromium # web browser
    python3 # programming language
    file # file type identification
    fastfetch # system info tool
    audacity # audio editor
    mkcert # local dev cert
    gnome-calculator # calculator
    mpv # media player
    imv # image viewer
    ripgrep # search tool
    fd # file search tool
    unzip # unzip utility
    p7zip # 7z/rar/etc archives from the terminal (nautilus extracts natively via gnome-autoar)
    file-roller # archive manager, default handler for zip/tar/7z
    lazygit # git UI
    nixfmt # Nix formatter
    nixd # Nix language server
    teams-for-linux # Microsoft Teams client
    gnome-disk-utility # disk management
    libreoffice # office suite
    gh # GitHub CLI
    gdu # disk usage analyzer
    lazydocker # Docker UI
    obsidian # note-taking app
    blender # 3D modeling software
    gnome-text-editor # basic text editor
    papers # document viewer / editor
    beekeeper-studio # data-base management tool
    bruno # api management tool
    postman # api managment tool
    dotnet-sdk_10 # .NET 10 SDK
    vlc # video player
    orca-slicer # 3D printing slicer
    zapzap # whatsapp client
    angryipscanner # network scanner
    solaar # Logitech mouse/keyboard manager
    freecad # 3d cad software
    prusa-slicer # 3d printing slicer
    brave # chromium based browser
  ];

  nixpkgs.config.permittedInsecurePackages = [
    "beekeeper-studio-6.1.4"
  ];

  # udev rules so solaar can talk to Logitech receivers without root.
  hardware.logitech.wireless.enable = true;

  # Home environment; the host sets home.stateVersion.
  home-manager.users.${user} = {
    imports = [ ../modules/home ];

    # Same theme as the system-level Stylix config.
    theme.name = config.wayland-desktop.themeName;

    # making sure that npm lib folder exists for npm link commands.
    home.file.".npm/lib/.keep".text = "";

    programs = {
      # Enable manually to allow Stylix to target it.
      btop.enable = true;
      npm.enable = true;

      # setting up default git credentials for private github.
      git = {
        enable = true;
        settings = {
          user.name = "Connor du Toit";
          user.email = "connordutoit@gmail.com";
          init.defaultBranch = "main";
        };
      };
    };

    # Hide launcher entries for tools that are only opened from other apps.
    xdg.desktopEntries =
      lib.genAttrs
        [
          "uuctl"
          "qt5ct"
          "qt6ct"
          "nvidia-settings"
        ]
        (name: {
          inherit name;
          noDisplay = true;
        });
  };
}
