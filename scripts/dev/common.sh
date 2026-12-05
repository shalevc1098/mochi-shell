# shared by the dev scripts: where the repo, the log and Quickshell are
REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
SHELL_DIR="$REPO/shell"
DEV_DIR="${XDG_RUNTIME_DIR:-/tmp}/mochi-dev"
LOG="$DEV_DIR/qs.log"
QS="${QS:-qs}" # from `nix develop`, or set QS to a quickshell binary
mkdir -p "$DEV_DIR"
# the dev instance's processes: Quickshell started with `-p <repo>/shell` (by name, never by a
# loose pattern: that once matched the wrong process)
dev_pids() {
    for p in $(pgrep -f -- "-p $SHELL_DIR\$"); do
        case "$(ps -p "$p" -o comm= 2>/dev/null)" in
            qs|quickshell|.quickshell-wra*) echo "$p" ;;
        esac
    done
}
