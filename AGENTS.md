# AGENTS.md — youtube_download

## What this is
A YouTube downloader: `yt-dlp` fetches the video and the subtitles, ffmpeg
converts the vtt to srt and burns the subtitle into the video.

The repository holds README, LICENSE (GPL-3.0), the Python `.gitignore`, the
`yt-dlp` standalone binary (40 MB, executable) and `ask.sh`.

## Repo
- Remote `git@github.com:veto8/youtube_download.git`, branch `main` (the `veto8` GitHub account)
- License GPL-3.0
- Python project: the `.gitignore` is the GitHub Python template (Ruff cache, PyPI, Marimo and Streamlit secrets are already ignored)
- The `yt-dlp` binary is **not** covered by the `.gitignore` — decide whether it is tracked in git or ignored and fetched on demand before the first commit

## Task runner (`ask.sh` + `ask.d/`)
`ask.sh` is the menu and dispatcher only; the menu is built from the `# id:` / `# desc:` headers of the scripts in `ask.d/`. Adding a task means one new script in `ask.d/` — no edit to `ask.sh`. The user runs it; the agent never does.

| ID | Script | Task |
|----|--------|------|
| 1 | `ask.d/download_with_subtitle.sh` | Download YouTube with subtitle — the whole flow: check, download, rename, vtt to srt, burn, save |
| 0 | — | Exit |

- `BURN_SUB_LANG` (default `th`) is the default for the subtitle language prompt, `BURN_BROWSER` (default `firefox`) the browser for the cookies. The task asks for the URL and the language code; an empty answer to the language prompt takes the default. Both answers are kept for the running `ask.sh` session in `work/.session.<pid>` (the task's parent PID), so a second run of task 1 does not ask again.
- The download uses `--cookies-from-browser`, `--write-auto-sub --write-sub --sub-lang` and `--no-playlist` — the last one so a URL with a `list=` parameter (a radio playlist) does not pull the whole playlist.
- The file names are sanitized to letters and digits only, max 40 characters — that is what makes the ffmpeg `subtitles=<file>` filter work without path escaping.
- **The subtitle file keeps the language in its name** (`<name>.th.vtt` → `<name>.th.srt`), the video does not — so the burn step picks the srt with `pick_srt()` (the requested language first, then `<name>.srt`, then any `<name>*.srt`). A plain `<video stem>.srt` lookup finds nothing and the row would be skipped.
- The work happens in `work/`, the finished videos in `out/<name>/` together with the srt.

## Structure
- `yt-dlp` — upstream standalone binary, the downloader itself
- `ask.sh` — task switch (menu + dispatch, built from `ask.d/` headers)
- `ask.d/download_with_subtitle.sh` — the download/convert/burn/save flow
- `youtube_download.svg` — logo
- (keep this list current)

## Conventions
- No comments in code unless asked.
- The agent does not run, build or install anything — the user does that.
- The user runs git; the agent never runs a git command.
- After writing files: `chown -R 1000:33 <dir>` and `chmod -R g+w <dir>`.
