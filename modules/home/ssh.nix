{ ... }:

let
  gitHost = identityFile: {
    User = "git";
    IdentityFile = identityFile;
    IdentitiesOnly = true;
    AddKeysToAgent = "yes";
  };
in
{
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;

    settings = {
      # Create: `ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519`; copy with `wl-copy < ~/.ssh/id_ed25519.pub`.
      "github.com" = gitHost "~/.ssh/id_ed25519";
      "gitlab.com" = gitHost "~/.ssh/id_ed25519";

      # Create: `ssh-keygen -t rsa -b 4096 -f ~/.ssh/id_rsa_azure`; copy with `wl-copy < ~/.ssh/id_rsa_azure.pub`.
      "ssh.dev.azure.com" = gitHost "~/.ssh/id_rsa_azure";

      # Switchwire 3D printer (MainsailOS on a Pi 3B). Install key: `ssh-copy-id -i ~/.ssh/id_ed25519.pub pi@switchwire.local`.
      "switchwire" = {
        HostName = "switchwire.local";
        User = "pi";
        IdentityFile = "~/.ssh/id_ed25519";
        IdentitiesOnly = true;
        AddKeysToAgent = "yes";
      };
    };
  };

  # Replace the old manually-created config on the first activation.
  home.file.".ssh/config".force = true;
}
