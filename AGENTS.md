# AGENTS.md — youtube_download

## What this is
A YouTube downloader. The repository is new: README, LICENSE (GPL-3.0), the
Python `.gitignore` and the `yt-dlp` standalone binary (40 MB, executable) —
the wrapper code around it does not exist yet.

## Repo
- Remote `git@github.com:veto8/youtube_download.git`, branch `main` (the `veto8` GitHub account)
- License GPL-3.0
- Python project: the `.gitignore` is the GitHub Python template (Ruff cache, PyPI, Marimo and Streamlit secrets are already ignored)
- The `yt-dlp` binary is **not** covered by the `.gitignore` — decide whether it is tracked in git or ignored and fetched on demand before the first commit

## Structure
- `yt-dlp` — upstream standalone binary, the downloader itself
- `youtube_download.svg` — logo
- (the wrapper code lands here; keep this list current)

## Conventions
- No comments in code unless asked.
- The agent does not run, build or install anything — the user does that.
- The user runs git; the agent never runs a git command.
- After writing files: `chown -R 1000:33 <dir>` and `chmod -R g+w <dir>`.
