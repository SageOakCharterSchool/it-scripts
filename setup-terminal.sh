#!/bin/bash
# =====================================================================
#  Terminal setup: Ghostty + zsh + Oh My Zsh + Powerlevel10k + CLI tools
#  Run with:  bash setup-terminal.sh
#  For Apple Silicon Macs. Safe to run more than once.
# =====================================================================
set -euo pipefail

BACKUP_DIR="$HOME/terminal-setup-backup-$(date +%Y%m%d-%H%M%S)"
GREEN=$'\033[32m'; YELLOW=$'\033[33m'; RED=$'\033[31m'; BOLD=$'\033[1m'; RESET=$'\033[0m'
step() { printf "\n${BOLD}==> %s${RESET}\n" "$1"; }
ok()   { printf "${GREEN}    %s${RESET}\n" "$1"; }
warn() { printf "${YELLOW}    %s${RESET}\n" "$1"; }
die()  { printf "${RED}Error: %s${RESET}\n" "$1"; exit 1; }

# ---------------------------------------------------------------------
# 0. Checks and confirmation
# ---------------------------------------------------------------------
[[ "$(uname -s)" == "Darwin" ]] || die "This script only runs on macOS."
[[ "$(uname -m)" == "arm64" ]] || die "This script is for Apple Silicon Macs."
[[ $EUID -ne 0 ]] || die "Run this as yourself, not with sudo."

cat <<MSG

${BOLD}This script will set up your terminal:${RESET}
  - Install Homebrew (if missing), Ghostty, a Nerd Font, and command-line tools
  - Install Oh My Zsh and the Powerlevel10k prompt
  - Replace ~/.zshrc, ~/.p10k.zsh, ~/.nanorc, and the Ghostty config

Your current files will be backed up to:
  $BACKUP_DIR

MSG
read -r -p "Continue? (y/N) " reply
[[ "$reply" =~ ^[Yy]$ ]] || { echo "Stopped. Nothing changed."; exit 0; }

# ---------------------------------------------------------------------
# 1. Back up existing files
# ---------------------------------------------------------------------
step "Backing up your current files"
mkdir -p "$BACKUP_DIR"
for f in .zshrc .zprofile .p10k.zsh .nanorc; do
  if [[ -e "$HOME/$f" ]]; then cp -p "$HOME/$f" "$BACKUP_DIR/$f"; ok "Saved $f"; fi
done
if [[ -d "$HOME/.config/ghostty" ]]; then
  cp -Rp "$HOME/.config/ghostty" "$BACKUP_DIR/ghostty"; ok "Saved Ghostty config"
fi

# ---------------------------------------------------------------------
# 2. Homebrew
# ---------------------------------------------------------------------
step "Homebrew"
if [[ ! -x /opt/homebrew/bin/brew ]]; then
  warn "Installing Homebrew. You may be asked for your Mac password."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
else
  ok "Already installed"
fi
eval "$(/opt/homebrew/bin/brew shellenv)"
touch "$HOME/.zprofile"
if ! grep -q 'brew shellenv' "$HOME/.zprofile"; then
  printf '\neval "$(/opt/homebrew/bin/brew shellenv zsh)"\n' >> "$HOME/.zprofile"
  ok "Added Homebrew to ~/.zprofile"
fi

# ---------------------------------------------------------------------
# 3. Apps, font, and tools
# ---------------------------------------------------------------------
step "Installing Ghostty, the font, and command-line tools"
brew bundle --file=- <<'BREWFILE'
# Terminal app and font
cask "ghostty"
cask "font-meslo-lg-nerd-font"

# Prompt and shell add-ons
brew "powerlevel10k"
brew "zsh-autosuggestions"
brew "zsh-syntax-highlighting"

# Command-line tools
brew "atuin"
brew "bat"
brew "btop"
brew "eza"
brew "fastfetch"
brew "fd"
brew "fzf"
brew "htop"
brew "jq"
brew "nano"
brew "ncdu"
brew "ripgrep"
brew "tealdeer"
brew "tree"
brew "watch"
brew "wget"
brew "yazi"
brew "zoxide"
BREWFILE
ok "Done"

# ---------------------------------------------------------------------
# 4. Oh My Zsh
# ---------------------------------------------------------------------
step "Oh My Zsh"
if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
  RUNZSH=no CHSH=no KEEP_ZSHRC=yes sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
  ok "Installed"
else
  ok "Already installed"
fi
if [[ "$(dscl . -read "/Users/$USER" UserShell | awk '{print $2}')" != "/bin/zsh" ]]; then
  warn "Setting zsh as your default shell. You may be asked for your password."
  chsh -s /bin/zsh
fi

# ---------------------------------------------------------------------
# 5. Config files
# ---------------------------------------------------------------------
step "Writing config files"

cat > "$HOME/.zshrc" <<'ZSHRC'
# Powerlevel10k instant prompt. Keep this at the top of ~/.zshrc.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi
typeset -g POWERLEVEL9K_INSTANT_PROMPT=quiet

# Oh My Zsh
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME=""
zstyle ':omz:update' mode auto      # update automatically without asking
plugins=(git)
source $ZSH/oh-my-zsh.sh

# Prompt (Powerlevel10k). To change it, run: p10k configure
source /opt/homebrew/share/powerlevel10k/powerlevel10k.zsh-theme
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# Gray suggestions from your history as you type (press Right Arrow to accept)
source /opt/homebrew/share/zsh-autosuggestions/zsh-autosuggestions.zsh

# History
HISTSIZE=1000000
SAVEHIST=1000000

# Aliases
alias ls='eza'
alias ll='eza -la'
alias cat='bat'
alias hg='history | grep'

# Man pages in color through bat
export MANPAGER="sh -c 'col -bx | bat -l man -p'"

# Tools
eval "$(zoxide init zsh)"
source <(fzf --zsh)
eval "$(atuin init zsh)"

# Path
export PATH="$HOME/.local/bin:$PATH"

# Syntax highlighting (must load last)
source /opt/homebrew/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
ZSHRC
ok "Wrote ~/.zshrc"

cat > "$HOME/.nanorc" <<'NANORC'
set linenumbers
NANORC
ok "Wrote ~/.nanorc"

mkdir -p "$HOME/.config/ghostty"
cat > "$HOME/.config/ghostty/config" <<'GHOSTTY'
font-family = MesloLGS Nerd Font Mono
font-size = 13
theme = Dracula+
window-decoration = auto
clipboard-paste-bracketed-safe = true
resize-overlay = never
scrollback-limit = 500000000
scrollbar = system
keybind = super+shift+o=write_scrollback_file:open
GHOSTTY
ok "Wrote Ghostty config"

# Powerlevel10k prompt settings (Rainbow, 2-line, transient prompt)
P10K_SHA="edc627688ad2616bdbc23c90f46deed8c809c687bedaa1aaffc5e8942adb82dc"
base64 -D <<'P10K' | gunzip > "$HOME/.p10k.zsh"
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
QfcU8TvervLo/wGCPB78uXQBAA==
P10K
[[ "$(shasum -a 256 "$HOME/.p10k.zsh" | awk '{print $1}')" == "$P10K_SHA" ]] \
  || die "The prompt settings file did not unpack correctly. Your old files are in $BACKUP_DIR"
ok "Wrote ~/.p10k.zsh"

# ---------------------------------------------------------------------
# 6. Finishing touches
# ---------------------------------------------------------------------
step "Finishing up"
/bin/zsh -n "$HOME/.zshrc" && ok "~/.zshrc passed a syntax check"
if [[ -s "$HOME/.zsh_history" ]]; then
  atuin import zsh >/dev/null 2>&1 && ok "Imported your shell history into Atuin" || warn "Atuin history import skipped"
fi
tldr --update >/dev/null 2>&1 && ok "Downloaded tldr pages" || warn "tldr pages will download the first time you run tldr"

cat <<MSG

${GREEN}${BOLD}All set.${RESET}

Next steps:
  1. Quit any open Terminal or iTerm2 windows.
  2. Open ${BOLD}Ghostty${RESET} from Applications (or Spotlight).
  3. Your new prompt appears in the first window.

Your old files are saved in:
  $BACKUP_DIR

To undo, copy them back into your home folder.
MSG
