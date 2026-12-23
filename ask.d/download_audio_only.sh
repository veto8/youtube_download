#!/bin/sh
# id: 2
# group: Audio
# desc: Download YouTube audio only

ROOT=$(cd "$(dirname "$0")/.." && pwd)
export PATH="$HOME/.deno/bin:$PATH"

YTDLP="$ROOT/yt-dlp"
WORK_DIR="$ROOT/work"
OUT_DIR="$ROOT/out"
BROWSER="${BURN_BROWSER:-firefox}"
FORMAT_DEFAULT="${AUDIO_FORMAT:-mp3}"
SUPPORTED_FORMATS="aac alac flac m4a mp3 opus vorbis wav"
STATE_FILE="$WORK_DIR/.session-audio.$PPID"

URL=""
AUDIO_FORMAT=""

if [ -f "$STATE_FILE" ]; then
  {
    read -r URL
    read -r AUDIO_FORMAT
  } < "$STATE_FILE" || true
fi

save_state() {
  mkdir -p "$WORK_DIR"
  printf '%s\n%s\n' "$URL" "$AUDIO_FORMAT" > "$STATE_FILE"
}

ask_url() {
  if [ -z "$URL" ]; then
    printf "  YouTube URL: "
    read URL
  fi
  [ -n "$URL" ] || {
    printf "  No URL given\n"
    return 1
  }
  return 0
}

ask_format() {
  if [ -z "$AUDIO_FORMAT" ]; then
    printf "  Audio format [aac/alac/flac/m4a/mp3/opus/vorbis/wav] (%s): " "$FORMAT_DEFAULT"
    read fmt
    AUDIO_FORMAT="${fmt:-$FORMAT_DEFAULT}"
  fi
  AUDIO_FORMAT=$(printf '%s' "$AUDIO_FORMAT" | tr '[:upper:]' '[:lower:]')
  for supported in $SUPPORTED_FORMATS; do
    [ "$AUDIO_FORMAT" = "$supported" ] && return 0
  done
  printf "  Unsupported audio format: %s\n" "$AUDIO_FORMAT"
  return 1
}

safe_name() {
  printf '%s' "$1" | tr -cd 'A-Za-z0-9' | cut -c1-40
}

check_env() {
  printf "...Checking the environment\n"
  missing=0
  if [ -x "$YTDLP" ]; then
    printf "  yt-dlp: %s\n" "$YTDLP"
  else
    printf "  yt-dlp: NOT FOUND at %s\n" "$YTDLP"
    missing=1
  fi
  if command -v ffmpeg >/dev/null 2>&1; then
    printf "  ffmpeg: %s\n" "$(command -v ffmpeg)"
  else
    printf "  ffmpeg: NOT FOUND - install it (apt-get install ffmpeg)\n"
    missing=1
  fi
  if command -v deno >/dev/null 2>&1; then
    printf "  deno: %s\n" "$(command -v deno)"
  else
    printf "  deno: NOT FOUND - run task 3 (some YouTube formats need it)\n"
  fi
  if [ "$missing" = 1 ]; then
    printf "  Not everything is in place\n"
    return 1
  fi
  printf "  Everything is in place\n"
}

download_audio() {
  printf "...Downloading audio as %s\n" "$AUDIO_FORMAT"
  mkdir -p "$WORK_DIR"
  if [ "$AUDIO_FORMAT" = "m4a" ]; then
    "$YTDLP" --cookies-from-browser "$BROWSER" --no-playlist \
      -f "140/bestaudio[ext=m4a]/bestaudio" --audio-format m4a \
      -o "$WORK_DIR/%(title)s.%(ext)s" "$URL"
  else
    "$YTDLP" --cookies-from-browser "$BROWSER" --no-playlist \
      -x --audio-format "$AUDIO_FORMAT" \
      -o "$WORK_DIR/%(title)s.%(ext)s" "$URL"
  fi
}

save_audio() {
  printf "...Saving the %s\n" "$AUDIO_FORMAT"
  ext=".$AUDIO_FORMAT"
  saved=0
  for f in "$WORK_DIR"/*"$ext"; do
    [ -f "$f" ] || continue
    base=$(basename "$f")
    stem=${base%$ext}
    safe=$(safe_name "$stem")
    [ -n "$safe" ] || safe="audio$(date +%s)"
    mkdir -p "$OUT_DIR"
    mv "$f" "$OUT_DIR/$safe$ext"
    printf "  %s -> %s\n" "$base" "$OUT_DIR/$safe$ext"
    saved=1
  done
  if [ "$saved" = 0 ]; then
    printf "  No %s file found in %s\n" "$AUDIO_FORMAT" "$WORK_DIR"
    return 1
  fi
}

download_audio_only() {
  check_env || return 1
  ask_url || return 1
  ask_format || return 1
  save_state
  download_audio || return 1
  save_audio
}

download_audio_only
