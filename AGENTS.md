Agent7: read Agents7.md first.

# AGENTS.md — youtube_download

## What this is
A YouTube downloader: `yt-dlp` fetches the video and the subtitles, ffmpeg
converts the vtt to srt and burns the subtitle into the video.

The working tree holds README, LICENSE (GPL-3.0), the Python `.gitignore`,
`ask.sh`, and a `yt-dlp` standalone binary that is gitignored and fetched on
demand by task 3.

## Repo
- Remote `git@github.com:veto8/youtube_download.git`, branch `main` (the `veto8` GitHub account)
- License GPL-3.0
- Python project: the `.gitignore` is the GitHub Python template (Ruff cache, PyPI, Marimo and Streamlit secrets are already ignored)
- The `yt-dlp` binary is ignored by `.gitignore` (`/yt-dlp`) and fetched on demand by task 3; it is not tracked in git

## Task runner (`ask.sh` + `ask.d/`)
`ask.sh` is the menu and dispatcher only; the menu is built from the `# id:` / `# group:` / `# desc:` headers of the scripts in `ask.d/`. Adding a task means one new script in `ask.d/` — no edit to `ask.sh`. The menu shows three sections in this order: **Setup and check**, **Audio**, **Video**. `ask.sh` ranks those group names first and puts any unknown group last. The user runs it; the agent never does.

| Section | ID | Script | Task |
|---------|----|--------|------|
| Setup and check | 3 | `ask.d/setup_tools.sh` | Setup tools — verify/fetch yt-dlp, install deno + ffmpeg, check the cookie browser |
| Audio | 2 | `ask.d/download_audio_only.sh` | Download YouTube audio only — one URL or a list, prompts for format (default mp3) and saves it directly in `out/` |
| Video | 1 | `ask.d/download_with_subtitle.sh` | Download YouTube with subtitle — the whole flow: check, download, rename, vtt to srt, burn, save |
| — | 0 | — | Exit |

- `BURN_SUB_LANG` (default `th`) is the default for the subtitle language prompt, `BURN_BROWSER` (default `firefox`) the browser for the cookies. The task asks for the URL and the language code; an empty answer to the language prompt takes the default. Both answers are kept for the running `ask.sh` session in `work/.session.<pid>` (the task's parent PID), so a second run of task 1 does not ask again.
- The download uses `--cookies-from-browser`, `--write-auto-sub --write-sub --sub-lang` and `--no-playlist` — the last one so a URL with a `list=` parameter (a radio playlist) does not pull the whole playlist.
- The file names are sanitized to letters and digits only, max 40 characters — that is what makes the ffmpeg `subtitles=<file>` filter work without path escaping.
- **The subtitle file keeps the language in its name** (`<name>.th.vtt` → `<name>.th.srt`), the video does not — so the burn step picks the srt with `pick_srt()` (the requested language first, then `<name>.srt`, then any `<name>*.srt`). A plain `<video stem>.srt` lookup finds nothing and the row would be skipped.
- The work happens in `work/`, the finished videos in `out/<name>/` together with the srt.
- Task 2 uses the same `BURN_BROWSER` cookie browser and `--no-playlist`. It prompts for one of `aac alac flac m4a mp3 opus vorbis wav`, defaulting to `mp3` (`AUDIO_FORMAT` env var overrides the default), and asks for new URLs on every run: one or more, separated by spaces or lines, or the path of a text file with URLs (lines starting with `#` are skipped); an empty line ends the input and duplicates are dropped. The list is kept in `work/.list-audio.<pid>` while the task runs. Each URL is downloaded and saved before the next one; a URL with errors does not stop the list and is named at the end. A second file with the same sanitized name in one run gets `_2`, `_3`. A `playlist?list=` URL downloads the whole playlist, a `watch?v=...&list=` URL only that video. The task also offers the last used format as the default within the running `ask.sh` session, kept in `work/.session-audio.<pid>`. For `m4a` it runs `yt-dlp -f "140/bestaudio[ext=m4a]/bestaudio" --audio-format m4a` — format 140 first, with a fallback so a YouTube response that omits 140 still downloads; for every other format it runs `yt-dlp -x --audio-format <format>`. The file is saved to `out/<name>.<format>`.
- Task 3 checks the bundled `yt-dlp`, fetches the Linux x86_64 standalone binary from GitHub if missing, installs `deno` via the official installer to `$HOME/.deno` after confirmation, installs `ffmpeg` via `apt-get` after confirmation when missing, and reports whether the `BURN_BROWSER` cookie browser exists. All download tasks put `$HOME/.deno/bin` on `PATH` so yt-dlp finds the JS runtime.

## Programs used
- `/bin/sh` — runs `ask.sh` and the scripts in `ask.d/`
- `yt-dlp` — bundled standalone binary in the repo root; downloads video/audio/subtitles
- `ffmpeg` — converts vtt to srt, burns subtitles, and converts audio formats
- `deno` — JavaScript runtime for yt-dlp's YouTube extractor; without it some formats like 140 disappear
- Browser named by `BURN_BROWSER` (default `firefox`) — supplies cookies via `--cookies-from-browser`
- `curl` or `wget` — only needed by task 3 to fetch `yt-dlp` if it is missing
- `apt-get` with `sudo`/root — only needed by task 3 to install `ffmpeg`

## Structure
- `yt-dlp` — upstream standalone binary, the downloader itself
- `ask.sh` — task switch (menu + dispatch, built from `ask.d/` headers)
- `ask.d/download_with_subtitle.sh` — the download/convert/burn/save flow
- `ask.d/download_audio_only.sh` — the audio-only mp3 download/save flow
- `ask.d/setup_tools.sh` — checks/fetches yt-dlp, installs deno + ffmpeg, checks the cookie browser
- `youtube_download.svg` — logo
- `pages/public/` — static project page (`index.html` + logo)
- (keep this list current)

## Conventions
- Every script in `ask.d/` carries `# id:`, `# group:`, and `# desc:` metadata; the group is one of `Setup and check`, `Audio`, `Video`.
- No comments in code unless asked.
- The agent does not run, build or install anything — the user does that.
- The user runs git; the agent never runs a git command.
- After writing files: `chown -R 1000:33 <dir>` and `chmod -R g+w <dir>`.
