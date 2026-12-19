# desktop apps and CLI tools, plus the settings specific apps need.
{ pkgs, ... }:
{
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

  # NVIDIA rejects WebKitGTK's DMA-BUF buffers, crashing WebKit apps (e.g. orca-slicer) with Wayland "Error 71".
  environment.sessionVariables.WEBKIT_DISABLE_DMABUF_RENDERER = "1";
}
