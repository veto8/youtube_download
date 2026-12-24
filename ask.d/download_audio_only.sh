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
LIST_FILE="$WORK_DIR/.list-audio.$$"
SAVED_NAMES=" "

URL=""
AUDIO_FORMAT=""

if [ -f "$STATE_FILE" ]; then
  read -r last < "$STATE_FILE" || true
  case " $SUPPORTED_FORMATS " in
    *" $last "*) [ -n "$last" ] && FORMAT_DEFAULT="$last" ;;
  esac
fi

save_state() {
  mkdir -p "$WORK_DIR"
  printf '%s\n' "$AUDIO_FORMAT" > "$STATE_FILE"
}

split_urls() {
  grep -v '^[[:space:]]*#' | tr -s ' \t\r' '\n' | sed '/^$/d'
}

ask_urls() {
  mkdir -p "$WORK_DIR"
  : > "$LIST_FILE"
  printf "  YouTube URLs: one or more, or the path of a text file with URLs\n"
  printf "  An empty line starts the download\n"
  while true; do
    printf "  URL: "
    read -r line || [ -n "$line" ] || break
    [ -n "$line" ] || break
    path=$line
    case "$path" in
      "~/"*) path="$HOME/${path#??}" ;;
    esac
    if [ -f "$path" ]; then
      split_urls < "$path" >> "$LIST_FILE"
    else
      printf '%s\n' "$line" | split_urls >> "$LIST_FILE"
    fi
  done
  awk '!seen[$0]++' "$LIST_FILE" > "$LIST_FILE.tmp" && mv "$LIST_FILE.tmp" "$LIST_FILE"
  TOTAL=$(awk 'END { print NR }' "$LIST_FILE")
  if [ "$TOTAL" -eq 0 ]; then
    printf "  No URL given\n"
    return 1
  fi
  printf "  URLs in the list: %s\n" "$TOTAL"
}

ask_format() {
  printf "  Audio format [aac/alac/flac/m4a/mp3/opus/vorbis/wav] (%s): " "$FORMAT_DEFAULT"
  read -r fmt
  AUDIO_FORMAT="${fmt:-$FORMAT_DEFAULT}"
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
    name=$safe
    n=2
    while :; do
      case "$SAVED_NAMES" in
        *" $name "*) name="${safe}_$n"; n=$((n + 1)) ;;
        *) break ;;
      esac
    done
    safe=$name
    SAVED_NAMES="$SAVED_NAMES$safe "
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
  ask_urls || return 1
  ask_format || return 1
  save_state
  count=0
  failed=""
  failed_count=0
  while read -r URL <&3; do
    count=$((count + 1))
    printf "\n  [%s/%s] %s\n" "$count" "$TOTAL" "$URL"
    ok=1
    download_audio || ok=0
    save_audio || ok=0
    if [ "$ok" = 0 ]; then
      failed_count=$((failed_count + 1))
      failed="$failed    $URL
"
    fi
  done 3< "$LIST_FILE"
  printf "\n  URLs without errors: %s of %s\n" "$((TOTAL - failed_count))" "$TOTAL"
  if [ "$failed_count" -gt 0 ]; then
    printf "  URLs with errors:\n%s" "$failed"
    return 1
  fi
}

download_audio_only
rc=$?
rm -f "$LIST_FILE" "$LIST_FILE.tmp"
exit "$rc"
