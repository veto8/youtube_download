#!/bin/sh
# id: 3
# group: Setup and check
# desc: Setup tools (yt-dlp + deno + ffmpeg)

ROOT=$(cd "$(dirname "$0")/.." && pwd)
export PATH="$HOME/.deno/bin:$PATH"

YTDLP="$ROOT/yt-dlp"
YTDLP_URL="https://github.com/yt-dlp/yt-dlp/releases/latest/download/yt-dlp_linux"
DENO_DIR="${DENO_INSTALL:-$HOME/.deno}"
DENO_INSTALL_URL="https://deno.land/install.sh"
BROWSER="${BURN_BROWSER:-firefox}"

run_privileged() {
  if [ "$(id -u)" = "0" ]; then
    "$@"
  elif command -v sudo >/dev/null 2>&1; then
    sudo "$@"
  else
    printf "  Need root or sudo to install packages\n"
    return 1
  fi
}

fetch_ytdlp() {
  if [ -x "$YTDLP" ]; then
    printf "  yt-dlp: %s\n" "$YTDLP"
    return 0
  fi
  printf "  yt-dlp: missing or not executable at %s\n" "$YTDLP"
  if [ "$(uname -s)" != "Linux" ] || [ "$(uname -m)" != "x86_64" ]; then
    printf "  No standalone binary for %s %s - install yt-dlp manually\n" "$(uname -s)" "$(uname -m)"
    return 1
  fi
  if command -v curl >/dev/null 2>&1; then
    curl -fL "$YTDLP_URL" -o "$YTDLP" || return 1
  elif command -v wget >/dev/null 2>&1; then
    wget -O "$YTDLP" "$YTDLP_URL" || return 1
  else
    printf "  Need curl or wget to fetch yt-dlp\n"
    return 1
  fi
  chmod +x "$YTDLP" || return 1
  printf "  yt-dlp: fetched %s\n" "$YTDLP"
}

install_deno() {
  if command -v deno >/dev/null 2>&1; then
    printf "  deno: %s\n" "$(command -v deno)"
    return 0
  fi
  if [ -x "$DENO_DIR/bin/deno" ]; then
    export PATH="$DENO_DIR/bin:$PATH"
    printf "  deno: %s\n" "$(command -v deno)"
    return 0
  fi
  printf "  deno: NOT FOUND - yt-dlp needs it for full YouTube format extraction\n"
  printf "  Install deno to %s? [y/N] " "$DENO_DIR"
  read answer
  case "$answer" in
    y|Y|yes|YES) ;;
    *)
      printf "  Skipped deno install\n"
      return 1
      ;;
  esac
  if ! command -v curl >/dev/null 2>&1 && ! command -v wget >/dev/null 2>&1; then
    printf "  Need curl or wget to fetch the deno installer\n"
    return 1
  fi
  mkdir -p "$ROOT/work" || return 1
  installer="$ROOT/work/deno-install.sh"
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL "$DENO_INSTALL_URL" -o "$installer" || return 1
  else
    wget -O "$installer" "$DENO_INSTALL_URL" || return 1
  fi
  DENO_INSTALL="$DENO_DIR" sh "$installer" || return 1
  rm -f "$installer"
  export PATH="$DENO_DIR/bin:$PATH"
  command -v deno >/dev/null 2>&1 || return 1
  printf "  deno: %s\n" "$(command -v deno)"
}

install_ffmpeg() {
  if command -v ffmpeg >/dev/null 2>&1; then
    printf "  ffmpeg: %s\n" "$(command -v ffmpeg)"
    return 0
  fi
  printf "  ffmpeg: NOT FOUND\n"
  if ! command -v apt-get >/dev/null 2>&1; then
    printf "  apt-get not available - install ffmpeg manually\n"
    return 1
  fi
  printf "  Install ffmpeg with apt-get? [y/N] "
  read answer
  case "$answer" in
    y|Y|yes|YES) ;;
    *)
      printf "  Skipped ffmpeg install\n"
      return 1
      ;;
  esac
  run_privileged apt-get update || return 1
  run_privileged apt-get install -y ffmpeg || return 1
  command -v ffmpeg >/dev/null 2>&1 || return 1
  printf "  ffmpeg: %s\n" "$(command -v ffmpeg)"
}

check_browser() {
  if command -v "$BROWSER" >/dev/null 2>&1; then
    printf "  cookie browser: %s (%s)\n" "$BROWSER" "$(command -v "$BROWSER")"
  else
    printf "  cookie browser: %s NOT FOUND - set BURN_BROWSER to an installed browser\n" "$BROWSER"
  fi
  return 0
}

setup_tools() {
  printf "...Checking and setting up tools\n"
  fetch_ytdlp || return 1
  install_deno || return 1
  install_ffmpeg || return 1
  check_browser
  printf "  Setup finished\n"
}

setup_tools
