{ lib, pkgs, ... }:

let
  hyprwhspr-dictate = pkgs.writeShellScriptBin "hyprwhspr-dictate" ''
    set -u

    runtime="''${XDG_RUNTIME_DIR:?}/hyprwhspr"
    status="$runtime/recording_status"
    state="$runtime/visualizer_state"

    wait_ready() {
      for _ in $(seq 1 300); do
        [ -S "$runtime/hyprwhspr.sock" ] && return 0
        sleep 0.05
      done
      return 1
    }

    if ! systemctl --user is-active --quiet hyprwhspr.service; then
      systemctl --user start hyprwhspr.service || exit 1
      wait_ready || exit 1
      sleep 0.2
      hyprwhspr record start >/dev/null 2>&1
      exit 0
    fi

    if [ -f "$status" ]; then
      hyprwhspr record stop >/dev/null 2>&1
      for _ in $(seq 1 1200); do
        case "$(cat "$state" 2>/dev/null)" in
          success | error) break ;;
        esac
        sleep 0.1
      done
      systemctl --user stop hyprwhspr.service
      exit 0
    fi

    if [ "$(cat "$state" 2>/dev/null)" != "processing" ]; then
      hyprwhspr record start >/dev/null 2>&1
    fi
  '';

  hyprwhspr-save-transcript = pkgs.writeShellScriptBin "hyprwhspr-save-transcript" ''
    set -u

    text="$(cat)"
    [ -n "$text" ] || exit 0

    data_dir="/home/sponge/Transcriptions"
    mkdir -p "$data_dir"
    log_file="$data_dir/transcripts-$(date +%d-%m-%y).log"
    {
      printf '\n[%s]\n' "$(date +%d-%m-%yT%T%z)"
      printf '%s\n' "$text"
    } >> "$log_file"
  '';
in
{
  services.hyprwhspr = {
    enable = true;
    users = [ "sponge" ];
  };

  # Started on demand by the Mango keybinding instead of at login.
  systemd.user.services.hyprwhspr.wantedBy = lib.mkForce [ ];

  environment.systemPackages = [
    hyprwhspr-dictate
    hyprwhspr-save-transcript
  ];
}
