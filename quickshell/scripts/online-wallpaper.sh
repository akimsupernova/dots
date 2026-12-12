set -u -o pipefail

URL="${1:-}"
DIR="${WALLPAPER_DIR:-$HOME/Pictures/Wallpapers}"
LOG="${XDG_RUNTIME_DIR:-/tmp}/online-wallpaper.log"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

log() { printf '%s %s\n' "$(date '+%H:%M:%S')" "$*" >>"$LOG"; }
notify() { command -v notify-send >/dev/null 2>&1 && notify-send -a Wallpaper "$@"; }
fail() {
  log "error: $*"
  notify "Online wallpaper failed" "$*"
  exit 1
}

[[ -n "$URL" ]] || fail "no URL given"
command -v curl >/dev/null 2>&1 || fail "curl is not installed"

if [[ ! "$URL" =~ ^https://([a-z0-9-]+\.)?wallhaven\.cc/[A-Za-z0-9/_.-]+\.(jpg|jpeg|png|webp)$ ]]; then
  fail "refusing unexpected URL: $URL"
fi

name="${URL##*/}"
dest="$DIR/$name"
mkdir -p "$DIR" || fail "cannot create $DIR"

if [[ -s "$dest" ]]; then
  log "cache hit: $dest"
else
  part="$DIR/.${name}.part"
  log "download: $URL"
  if ! curl --fail --silent --show-error --location \
       --retry 2 --connect-timeout 10 --max-time 120 \
       --output "$part" "$URL" 2>>"$LOG"; then
    rm -f "$part"
    fail "download failed (see $LOG)"
  fi
  [[ -s "$part" ]] || { rm -f "$part"; fail "downloaded file is empty"; }
  mv -f "$part" "$dest" || fail "cannot save $dest"
fi

exec bash "$SCRIPT_DIR/apply-wallpaper.sh" image "$dest"
