<img src="youtube_download.svg" alt="youtube_download" width="120">

# youtube_download

Tool to download videos from YouTube.

## Status

README, LICENSE (GPL-3.0), the Python `.gitignore`, a gitignored `yt-dlp`
standalone binary fetched on demand, and the `ask.sh` / `ask.d/` task runner:
task 1 downloads a video with subtitles, converts vtt to srt and burns the
subtitle in; task 2 downloads audio only from one URL or a list of URLs (mp3 default, other formats via
`-x --audio-format`); task 3 checks/installs yt-dlp, deno and ffmpeg.

Remote: `git@github.com:veto8/youtube_download.git`, branch `main`.
