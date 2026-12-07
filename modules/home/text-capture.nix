{ pkgs, lib, ... }:

let
  # Select a screen region, OCR it, and put the recognised text on the clipboard.
  textCapture = pkgs.writeShellScriptBin "text-capture" ''
    set -euo pipefail
    export PATH=${
      lib.makeBinPath [
        pkgs.grim
        pkgs.slurp
        pkgs.wayfreeze
        pkgs.wl-clipboard
        pkgs.libnotify
        pkgs.imagemagick
        (pkgs.tesseract.override { enableLanguages = [ "eng" ]; })
      ]
    }:$PATH

    # Freeze the desktop while selecting, like `screenshot`; the EXIT trap
    # always restores the live desktop when slurp is cancelled.
    freeze_pid=""
    cleanup() {
      if [ -n "$freeze_pid" ]; then
        kill "$freeze_pid" 2>/dev/null || true
        wait "$freeze_pid" 2>/dev/null || true
      fi
    }
    trap cleanup EXIT

    wayfreeze --hide-cursor &
    freeze_pid=$!
    sleep 0.1

    region=$(slurp)
    image=$(mktemp --suffix=.png)
    trap 'cleanup; rm -f "$image"' EXIT

    grim -g "$region" "$image"
    cleanup
    freeze_pid=""

    # Tesseract is tuned for ~300 DPI scans; upscaling screen text and dropping
    # colour noticeably improves accuracy on small UI fonts.
    text=$(magick "$image" -colorspace gray -resize 300% png:- \
      | tesseract - - --psm 6 2>/dev/null \
      | sed -e 's/\f//g' -e 's/[[:space:]]*$//' \
      | sed -e :a -e '/^\n*$/{$d;N;ba' -e '}')

    if [ -z "$text" ]; then
      notify-send --app-name="Text Capture" -u low "No text found" "Nothing was recognised in the selection."
      exit 1
    fi

    printf '%s' "$text" | wl-copy
    notify-send --app-name="Text Capture" -t 4000 "Text copied" "$(printf '%s' "$text" | head -c 200)"
  '';
in
{
  home.packages = [ textCapture ];
}
