#!/bin/sh
# id: 1
# group: Video
# desc: Download YouTube with subtitle

ROOT=$(cd "$(dirname "$0")/.." && pwd)
export PATH="$HOME/.deno/bin:$PATH"

YTDLP="$ROOT/yt-dlp"
WORK_DIR="$ROOT/work"
OUT_DIR="$ROOT/out"
SUB_LANG_DEFAULT="${BURN_SUB_LANG:-th}"
BROWSER="${BURN_BROWSER:-firefox}"
STATE_FILE="$WORK_DIR/.session.$PPID"

URL=""
SUB_LANG=""

if [ -f "$STATE_FILE" ]; then
  {
    read -r URL
    read -r SUB_LANG
  } < "$STATE_FILE"
fi

save_state() {
  mkdir -p "$WORK_DIR"
  printf '%s\n%s\n' "$URL" "$SUB_LANG" > "$STATE_FILE"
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

ask_lang() {
  if [ -z "$SUB_LANG" ]; then
    printf "  Subtitle language [%s]: " "$SUB_LANG_DEFAULT"
    read lang
    [ -n "$lang" ] && SUB_LANG="$lang"
    SUB_LANG="${SUB_LANG:-$SUB_LANG_DEFAULT}"
  fi
  return 0
}

safe_name() {
  printf '%s' "$1" | tr -cd 'A-Za-z0-9' | cut -c1-40
}

pick_srt() {
  stem="$1"
  if [ -f "$WORK_DIR/$stem.$SUB_LANG.srt" ]; then
    printf '%s' "$WORK_DIR/$stem.$SUB_LANG.srt"
    return 0
  fi
  if [ -f "$WORK_DIR/$stem.srt" ]; then
    printf '%s' "$WORK_DIR/$stem.srt"
    return 0
  fi
  ls -1 "$WORK_DIR/$stem"*.srt 2>/dev/null | head -1
}

check_env() {
  printf "...Checking the environment\n"
  missing=0
  if command -v ffmpeg >/dev/null 2>&1; then
    printf "  ffmpeg: %s\n" "$(command -v ffmpeg)"
  else
    printf "  ffmpeg: NOT FOUND - install it (apt-get install ffmpeg)\n"
    missing=1
  fi
  if [ -x "$YTDLP" ]; then
    printf "  yt-dlp: %s\n" "$YTDLP"
  else
    printf "  yt-dlp: NOT FOUND at %s\n" "$YTDLP"
    missing=1
  fi
  os=$(uname -s)
  arch=$(uname -m)
  printf "  system: %s %s\n" "$os" "$arch"
  if [ "$os" != "Linux" ] || [ "$arch" != "x86_64" ]; then
    printf "  Expected Linux on x86_64\n"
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

step1_download() {
  printf "...Step 1 — downloading the video and the subtitles (%s)\n" "$SUB_LANG"
  mkdir -p "$WORK_DIR"
  "$YTDLP" --cookies-from-browser "$BROWSER" --write-auto-sub --write-sub \
    --sub-lang "$SUB_LANG" --no-playlist \
    -o "$WORK_DIR/%(title)s.%(ext)s" "$URL"
}

step2_rename() {
  printf "...Step 2 — renaming the files\n"
  if [ ! -d "$WORK_DIR" ]; then
    printf "  No work directory\n"
    return 1
  fi
  for f in "$WORK_DIR"/*; do
    [ -f "$f" ] || continue
    base=$(basename "$f")
    case "$base" in
      *.th.vtt) ext=".th.vtt" ;;
      *.vtt) ext=".vtt" ;;
      *.srt) ext=".srt" ;;
      *.webm) ext=".webm" ;;
      *.mp4) ext=".mp4" ;;
      *.mkv) ext=".mkv" ;;
      *) continue ;;
    esac
    stem=${base%$ext}
    safe=$(safe_name "$stem")
    [ -n "$safe" ] || continue
    if [ "$base" != "$safe$ext" ]; then
      mv "$f" "$WORK_DIR/$safe$ext"
      printf "  %s -> %s\n" "$base" "$safe$ext"
    fi
  done
}

step3_convert() {
  printf "...Step 3 — converting the vtt files to srt\n"
  found=0
  for v in "$WORK_DIR"/*.vtt; do
    [ -f "$v" ] || continue
    found=1
    out="${v%.vtt}.srt"
    if ffmpeg -y -i "$v" "$out" >/dev/null 2>&1; then
      printf "  %s -> %s\n" "$(basename "$v")" "$(basename "$out")"
    else
      printf "  %s FAILED\n" "$(basename "$v")"
    fi
  done
  if [ "$found" = 0 ]; then
    printf "  No vtt files in %s\n" "$WORK_DIR"
    return 1
  fi
}

step4_burn() {
  printf "...Step 4 — burning the subtitles into the video\n"
  burned=0
  for v in "$WORK_DIR"/*.webm "$WORK_DIR"/*.mp4 "$WORK_DIR"/*.mkv; do
    [ -f "$v" ] || continue
    stem=$(basename "${v%.*}")
    srt=$(pick_srt "$stem")
    if [ -z "$srt" ]; then
      printf "  %s has no srt - skipped\n" "$(basename "$v")"
      continue
    fi
    out="$WORK_DIR/${stem}_sub.${v##*.}"
    if ffmpeg -y -i "$v" -filter_complex "subtitles=$srt" "$out" >/dev/null 2>&1; then
      printf "  %s + %s -> %s\n" "$(basename "$v")" "$(basename "$srt")" "$(basename "$out")"
      burned=1
    else
      printf "  %s FAILED\n" "$(basename "$v")"
    fi
  done
  if [ "$burned" = 0 ]; then
    printf "  Nothing burned\n"
    return 1
  fi
}

step5_save() {
  printf "...Step 5 — saving the subtitled video\n"
  saved=0
  for f in "$WORK_DIR"/*_sub.*; do
    [ -f "$f" ] || continue
    base=$(basename "$f")
    stem=${base%_sub.*}
    dir="$OUT_DIR/$stem"
    mkdir -p "$dir"
    mv "$f" "$dir/$base"
    srt=$(pick_srt "$stem")
    [ -n "$srt" ] && cp "$srt" "$dir/$(basename "$srt")"
    printf "  %s -> %s\n" "$base" "$dir/$base"
    saved=1
  done
  if [ "$saved" = 0 ]; then
    printf "  Nothing to save in %s\n" "$WORK_DIR"
    return 1
  fi
}

download_with_subtitle() {
  check_env || return 1
  ask_url || return 1
  ask_lang
  save_state
  step1_download || return 1
  step2_rename
  step3_convert
  step4_burn || return 1
  step5_save
}

download_with_subtitle
