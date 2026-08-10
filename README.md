# zsh-install

One-shot setup script for zsh + oh-my-zsh on Ubuntu under WSL2, with a
high-visibility prompt theme that avoids dark blue.

## Usage

```bash
bash setup-zsh.sh
```

You'll be prompted for your sudo password (for `apt` and `chsh`). When it
finishes, open a new terminal tab or run `exec zsh`.

The script is idempotent — safe to re-run; it skips anything already done.

## What it does

1. Installs `zsh`, `git`, and `curl` via apt
2. Installs [oh-my-zsh](https://ohmyz.sh/) unattended
3. Installs a custom **clearview** theme (`~/.oh-my-zsh/custom/themes/clearview.zsh-theme`):
   - Two-line prompt: `user@host` (green), current directory (yellow),
     git branch (magenta) with clean/dirty indicator
   - Live git status symbols: `+` staged, `!` modified, `?` untracked,
     `x` deleted, `>` renamed, `=` unmerged, `*` stashed, `^`/`v` ahead/behind
   - Prompt arrow turns red when the previous command failed
   - No dark blue anywhere
4. Recolors `ls` and tab-completion output so directories aren't dark blue —
   also fixes the unreadable blue-on-green rendering of `/mnt/c` directories
   under WSL (other-writable dirs show yellow, normal dirs bright cyan)
5. Carries over custom environment from `~/.bashrc` — any `export`/`PATH`
   lines you added beyond the stock Ubuntu skeleton are copied into
   `~/.zshrc` (zsh doesn't read `.bashrc` or `.profile`)
6. Sets zsh as the default shell via `chsh` (Windows Terminal picks this up
   on the next new tab)

## Customizing

- Prompt colors: edit the `%F{...}` color names in
  `~/.oh-my-zsh/custom/themes/clearview.zsh-theme`
- ls/completion colors: edit the `clearview-colors` block appended to
  `~/.zshrc`
- A pre-existing `~/.zshrc` is backed up by the oh-my-zsh installer to
  `~/.zshrc.pre-oh-my-zsh`; `~/.bashrc` is left untouched
