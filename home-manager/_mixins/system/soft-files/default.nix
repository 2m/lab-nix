{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.softFiles;
  repoRoot = ../../../..;

  cmpBin = "${pkgs.diffutils}/bin/cmp";
  diffBin = "${pkgs.diffutils}/bin/diff";
  installBin = "${pkgs.coreutils}/bin/install";

  forEachFile =
    fnName:
    lib.concatStringsSep "\n" (
      lib.mapAttrsToList (
        relTarget: source:
        let
          repoPath = lib.removePrefix "./" (lib.path.removePrefix repoRoot source);
        in
        "${fnName} ${lib.escapeShellArg relTarget} ${lib.escapeShellArg "${source}"} ${lib.escapeShellArg repoPath}"
      ) cfg
    );

  softFilesCli = pkgs.writeShellApplication {
    name = "soft-files";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.diffutils
      pkgs.git
    ];
    text = ''
      repo_root=$(git rev-parse --show-toplevel 2>/dev/null || printf '%s' "$HOME/projects/lab-nix")

      cmd_status() {
        local rel="$1" src="$2" _repo="$3"
        local target="$HOME/$rel"
        if [ ! -e "$target" ]; then
          printf 'missing   %s\n' "$rel"
        elif cmp -s "$src" "$target"; then
          printf 'in-sync   %s\n' "$rel"
        else
          printf 'modified  %s\n' "$rel"
        fi
      }

      cmd_diff() {
        local rel="$1" src="$2" repo="$3"
        local target="$HOME/$rel"
        if [ ! -e "$target" ]; then
          printf 'Missing live file: %s\n' "$target"
        elif ! cmp -s "$src" "$target"; then
          diff -u --label "nix:$repo" --label "live:$target" "$src" "$target" || true
        fi
      }

      cmd_import() {
        local rel="$1" src="$2" repo="$3"
        local target="$HOME/$rel"
        if [ -e "$target" ] && ! cmp -s "$src" "$target"; then
          mkdir -p "$(dirname "$repo_root/$repo")"
          cp "$target" "$repo_root/$repo"
          printf 'Imported %s -> %s\n' "$target" "$repo_root/$repo"
        fi
      }

      cmd_discard() {
        local rel="$1" src="$2" _repo="$3"
        local target="$HOME/$rel"
        mkdir -p "$(dirname "$target")"
        if [ -L "$target" ]; then
          rm -f "$target"
        fi
        install -m 0644 "$src" "$target"
        printf 'Restored %s from Nix source\n' "$target"
      }

      case "''${1:-status}" in
        status) ${forEachFile "cmd_status"} ;;
        diff) ${forEachFile "cmd_diff"} ;;
        import) ${forEachFile "cmd_import"} ;;
        discard) ${forEachFile "cmd_discard"} ;;
        *)
          printf 'Usage: soft-files {status|diff|import|discard}\n' >&2
          exit 2
          ;;
      esac
    '';
  };
in
{
  options.softFiles = lib.mkOption {
    type = lib.types.attrsOf lib.types.path;
    default = { };
    description = "Writable files copied into $HOME from Nix paths in this repo, warning on drift without overwriting local changes.";
  };

  config = lib.mkIf (cfg != { }) {
    home.packages = [ softFilesCli ];

    home.activation.softFiles = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      drift_found=0

      sync_soft_file() {
        local rel="$1" src="$2" repo="$3"
        local target="$HOME/$rel"
        if [ ! -e "$target" ] || [ -L "$target" ]; then
          run mkdir -p "$(dirname "$target")"
          if [ -L "$target" ]; then
            run rm -f "$target"
          fi
          run ${installBin} -m 0644 "$src" "$target"
        elif ! ${cmpBin} -s "$src" "$target"; then
          drift_found=1
          echo "" >&2
          echo "WARNING: Local modifications detected in softly managed file (leaving untouched):" >&2
          echo "  Live: $target" >&2
          echo "  Repo: $repo" >&2
          echo "" >&2
          ${diffBin} -u --label "nix:$repo" --label "live:$target" "$src" "$target" >&2 || true
        fi
      }

      ${forEachFile "sync_soft_file"}

      if [ "$drift_found" -ne 0 ]; then
        echo "" >&2
        echo "To reconcile softly managed files:" >&2
        echo "  - Import changes into lab-nix:  soft-files import" >&2
        echo "  - Discard local changes:        soft-files discard" >&2
        echo "" >&2
      fi
    '';
  };
}
