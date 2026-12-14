{ ... }:

{
  # disabling stylix's fish target, its OSC sequences also recolor the tty console.
  stylix.targets.fish.enable = false;

  programs = {
    fish = {
      enable = true;

      # loading secrets from a stable per-user path, independent of flake checkout/cwd.
      interactiveShellInit = ''
        set -g fish_greeting
        set -l env_file "$XDG_CONFIG_HOME/environment/secrets.env"

        if test -f "$env_file"
          for line in (grep -Ev '^\s*(#|$)' "$env_file")
            set -l parts (string split -m1 "=" $line)
            set -gx $parts[1] $parts[2]
          end
        end
      '';

      # nixos aliases for faster rebuilds, updates and home manager switching.
      functions = {
        rb = ''
          command pkexec --disable-internal-agent /run/current-system/sw/bin/nixos-rebuild switch --flake "$HOME/.src/nixos#"(hostname) --option warn-dirty false $argv; or return $status
          set -l generation (string match -r '\d+' (readlink /nix/var/nix/profiles/system))
          echo "Activated generation $generation (NixOS "(cat /run/current-system/nixos-version)")"
        '';

        sw = ''
          set -l activation (command nix build "$HOME/.src/nixos#nixosConfigurations."(hostname)".config.home-manager.users.$USER.home.activationPackage" --no-link --print-out-paths --option warn-dirty false); or return $status
          "$activation/activate"; or return $status
        '';

        # Asks for the password before updating, so nothing waits on it later: a root
        # process authenticated up front holds off until the update succeeds, then rebuilds.
        # It gives up if the update fails, this shell goes away, or it waits 30 minutes.
        up = ''
          set -l handoff (mktemp -d); or return 1
          command pkexec --disable-internal-agent /run/current-system/sw/bin/bash -c '
            handoff=$1 shell_pid=$2; shift 2
            touch "$handoff/ready"
            # An interrupted update leaves the shell alive, so stop waiting eventually.
            deadline=$((SECONDS + 1800))
            until [ -e "$handoff/go" ]; do
              kill -0 "$shell_pid" 2>/dev/null && [ "$SECONDS" -lt "$deadline" ] || exit 1
              sleep 0.5
            done
            [ "$(cat "$handoff/go")" = go ] || exit 1
            "$@"
            echo $? >"$handoff/status"
          ' bash $handoff $fish_pid /run/current-system/sw/bin/nixos-rebuild switch \
            --flake "$HOME/.src/nixos#"(hostname) --option warn-dirty false $argv &
          set -l root_pid $last_pid

          # Authenticated once the root process is running; pkexec exits if the prompt is cancelled.
          while not test -e $handoff/ready
            if not kill -0 $root_pid 2>/dev/null
              rm -rf $handoff
              echo "Authentication failed; nothing was updated." >&2
              return 1
            end
            sleep 0.2
          end

          if not command nix flake update --flake "$HOME/.src/nixos" --option warn-dirty false
            echo stop >$handoff/go
            wait $root_pid
            rm -rf $handoff
            return 1
          end

          echo go >$handoff/go
          wait $root_pid
          set -l rebuild_status (cat $handoff/status 2>/dev/null; or echo 1)
          rm -rf $handoff
          test "$rebuild_status" = 0; or return $rebuild_status
          set -l generation (string match -r '\d+' (readlink /nix/var/nix/profiles/system))
          echo "Activated generation $generation (NixOS "(cat /run/current-system/nixos-version)")"
        '';
      };

      # aliases for the shell.
      shellAliases = {
        ls = "eza -l --group-directories-first --icons=auto";
        lsa = "ls -a";
        lt = "eza --tree --level=4 --long --icons --git";
        lta = "lt -a";

        startw = "uwsm start hyprland-uwsm.desktop";
        ff = "fastfetch";
      };
    };

    # better cd.
    zoxide = {
      enable = true;
      options = [
        "--cmd"
        "cd"
      ];
    };

    # shell prompt.
    starship = {
      enable = true;
      settings = {
        add_newline = true;
        format = "$directory$character";

        directory = {
          format = "[$path](green) ";
          truncation_length = 0;
          truncate_to_repo = false;
          truncation_symbol = "";
        };

        character = {
          success_symbol = "[❯](bold green)";
          error_symbol = "[❯](bold red)";
        };
      };
    };
  };
}
