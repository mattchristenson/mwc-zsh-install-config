#!/usr/bin/env bash
#
# setup-zsh.sh — one-shot zsh + oh-my-zsh setup for Ubuntu on WSL2
#
# What it does:
#   1. Installs zsh, git, curl
#   2. Installs oh-my-zsh (unattended)
#   3. Installs a custom "clearview" theme: no dark blue, shows
#      user@host, working directory, git branch, and git status symbols
#   4. Recolors ls/completion output so directories aren't dark blue
#      (also fixes the unreadable blue-on-green for /mnt/c dirs)
#   5. Makes zsh your default shell
#
# Run:  bash setup-zsh.sh
# Then open a new terminal tab/window.

set -euo pipefail

echo "==> Installing packages (zsh, git, curl)..."
sudo apt-get update -y
sudo apt-get install -y zsh git curl

echo "==> Installing oh-my-zsh..."
if [ -d "$HOME/.oh-my-zsh" ]; then
    echo "    oh-my-zsh already installed, skipping."
else
    # RUNZSH=no  -> don't drop into zsh mid-script
    # CHSH=no    -> we handle the default-shell change ourselves below
    RUNZSH=no CHSH=no sh -c \
        "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" \
        "" --unattended
fi

ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
mkdir -p "$ZSH_CUSTOM/themes"

echo "==> Installing 'clearview' theme..."
cat > "$ZSH_CUSTOM/themes/clearview.zsh-theme" <<'THEME'
# clearview.zsh-theme
# High-visibility prompt with no dark blue.
# Line 1: user@host  ~/current/dir  on branch [status symbols]
# Line 2: ❯ (cyan on success, red after a failed command)
#
# Status symbols: + staged  ! modified  ? untracked  x deleted
#                 > renamed  = unmerged  * stashed  ^ ahead  v behind

setopt prompt_subst

ZSH_THEME_GIT_PROMPT_PREFIX="%F{white}on%f %F{magenta}"
ZSH_THEME_GIT_PROMPT_SUFFIX="%f"
ZSH_THEME_GIT_PROMPT_DIRTY="%f %F{yellow}✗%f"
ZSH_THEME_GIT_PROMPT_CLEAN="%f %F{green}✓%f"

# git_prompt_status symbols (each prefixed with a space so they read cleanly)
ZSH_THEME_GIT_PROMPT_ADDED=" %F{green}+%f"
ZSH_THEME_GIT_PROMPT_MODIFIED=" %F{yellow}!%f"
ZSH_THEME_GIT_PROMPT_UNTRACKED=" %F{cyan}?%f"
ZSH_THEME_GIT_PROMPT_DELETED=" %F{red}x%f"
ZSH_THEME_GIT_PROMPT_RENAMED=" %F{magenta}>%f"
ZSH_THEME_GIT_PROMPT_UNMERGED=" %F{red}=%f"
ZSH_THEME_GIT_PROMPT_STASHED=" %F{cyan}*%f"
ZSH_THEME_GIT_PROMPT_AHEAD=" %F{green}^%f"
ZSH_THEME_GIT_PROMPT_BEHIND=" %F{red}v%f"
ZSH_THEME_GIT_PROMPT_DIVERGED=" %F{red}^v%f"

PROMPT='%F{green}%n@%m%f %F{yellow}%~%f $(git_prompt_info)$(git_prompt_status)
%(?.%F{cyan}.%F{red})❯%f '
RPROMPT=''
THEME

echo "==> Configuring ~/.zshrc..."
ZSHRC="$HOME/.zshrc"
touch "$ZSHRC"

# Set the theme
if grep -q '^ZSH_THEME=' "$ZSHRC"; then
    sed -i 's/^ZSH_THEME=.*/ZSH_THEME="clearview"/' "$ZSHRC"
else
    echo 'ZSH_THEME="clearview"' >> "$ZSHRC"
fi

# Make sure the git plugin is enabled (provides git_prompt_status helpers)
if ! grep -q '^plugins=' "$ZSHRC"; then
    echo 'plugins=(git)' >> "$ZSHRC"
fi

# Recolor ls / tab-completion so directories aren't dark blue.
# di = directories -> bright cyan; ow = other-writable dirs (every dir on
# /mnt/c under WSL) -> yellow instead of blue-on-green; st/tw likewise.
if ! grep -q 'clearview-colors' "$ZSHRC"; then
    cat >> "$ZSHRC" <<'COLORS'

# clearview-colors: replace hard-to-see dark blue in ls/completion output
eval "$(dircolors -b)"
LS_COLORS="$(printf '%s' "$LS_COLORS" | sed -E \
    -e 's/(^|:)di=[0-9;]+/\1di=1;96/' \
    -e 's/(^|:)ow=[0-9;]+/\1ow=1;33/' \
    -e 's/(^|:)tw=[0-9;]+/\1tw=1;33/' \
    -e 's/(^|:)st=[0-9;]+/\1st=1;96/')"
export LS_COLORS
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
COLORS
fi

# Carry over custom environment from ~/.bashrc — zsh never reads .bashrc or
# .profile, so PATH additions and exports made there would otherwise be lost.
# Copies any 'export ...' / 'PATH=...' lines that aren't part of the stock
# Ubuntu skeleton and aren't already in ~/.zshrc.
echo "==> Carrying over custom PATH/exports from ~/.bashrc..."
if [ -f "$HOME/.bashrc" ] && ! grep -q 'clearview-env' "$ZSHRC"; then
    {
        echo ''
        echo '# clearview-env: custom environment carried over from ~/.bashrc'
    } >> "$ZSHRC"
    grep -E '^(export |PATH=)' "$HOME/.bashrc" | while IFS= read -r line; do
        grep -qxF "$line" /etc/skel/.bashrc 2>/dev/null && continue
        grep -qxF "$line" "$ZSHRC" && continue
        echo "    carrying over: $line"
        printf '%s\n' "$line" >> "$ZSHRC"
    done
fi

echo "==> Setting zsh as your default shell..."
ZSH_PATH="$(command -v zsh)"
if [ "${SHELL:-}" = "$ZSH_PATH" ]; then
    echo "    zsh is already the default shell."
else
    sudo chsh -s "$ZSH_PATH" "$USER"
fi

echo
echo "Done! Open a new terminal tab/window (or run 'exec zsh') to start using zsh."
