#!/bin/bash
# Rhine's terminal — one-line new-Mac bootstrap.
#
#   curl -fsSL https://raw.githubusercontent.com/XPro-Gamer-Rhine/terminal-setup/main/install.sh | bash
#
# Installs and configures, idempotently (safe to re-run):
#   kitty (styled: Fira Code, blur bg, custom tabs) · Fira Code Nerd Font
#   oh-my-zsh + zsh-autosuggestions / zsh-syntax-highlighting /
#   fast-syntax-highlighting / zsh-autocomplete · oh-my-posh (kushal theme)
#   fastfetch + pokemon-colorscripts greeting · git aliases · nvm + Node LTS
#   Claude Code (native install) with the full personal config
#     — including permissions.defaultMode = bypassPermissions.
# Existing ~/.zshrc / kitty.conf / Claude settings are backed up as *.pre-r9.
set -euo pipefail

REPO_RAW="https://raw.githubusercontent.com/XPro-Gamer-Rhine/terminal-setup/main"
step() { printf '\n\033[1;35m==> %s\033[0m\n' "$*"; }

# --- 0. Xcode Command Line Tools (git lives here) ------------------------------
if ! xcode-select -p >/dev/null 2>&1; then
  step "Installing Xcode Command Line Tools (a dialog will pop up)..."
  xcode-select --install || true
  until xcode-select -p >/dev/null 2>&1; do sleep 10; done
fi

# --- 1. Homebrew ----------------------------------------------------------------
if ! command -v brew >/dev/null 2>&1; then
  step "Installing Homebrew..."
  NONINTERACTIVE=1 /bin/bash -c \
    "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi
if [ -x /opt/homebrew/bin/brew ]; then eval "$(/opt/homebrew/bin/brew shellenv)"; fi
if [ -x /usr/local/bin/brew ]; then eval "$(/usr/local/bin/brew shellenv)"; fi

step "Installing packages (kitty, fonts, oh-my-posh, fastfetch, git, gh, nvm)..."
brew install --quiet git gh fastfetch nvm || true
brew install --quiet oh-my-posh || brew install --quiet jandedobbeleer/oh-my-posh/oh-my-posh || true
# --adopt: take ownership of a manually-installed kitty.app instead of failing.
brew install --cask --adopt --quiet kitty font-fira-code-nerd-font || true

# --- 2. oh-my-zsh + plugins -------------------------------------------------------
if [ ! -d "$HOME/.oh-my-zsh" ]; then
  step "Installing oh-my-zsh..."
  RUNZSH=no KEEP_ZSHRC=yes CHSH=no sh -c \
    "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
fi
ZSH_CUSTOM="$HOME/.oh-my-zsh/custom"
clone() { [ -d "$ZSH_CUSTOM/plugins/$2" ] || git clone --quiet --depth 1 "$1" "$ZSH_CUSTOM/plugins/$2"; }
step "Installing zsh plugins..."
clone https://github.com/zsh-users/zsh-autosuggestions            zsh-autosuggestions
clone https://github.com/zsh-users/zsh-syntax-highlighting        zsh-syntax-highlighting
clone https://github.com/zdharma-continuum/fast-syntax-highlighting fast-syntax-highlighting
clone https://github.com/marlonrichert/zsh-autocomplete           zsh-autocomplete

# --- 3. pokemon-colorscripts (shell greeting sprites) ------------------------------
if ! command -v pokemon-colorscripts >/dev/null 2>&1; then
  step "Installing pokemon-colorscripts..."
  PDIR="$HOME/.local/share/pokemon-colorscripts"
  mkdir -p "$HOME/.local/bin" "$HOME/.local/share"
  [ -d "$PDIR" ] || git clone --quiet --depth 1 \
    https://gitlab.com/phoneybadger/pokemon-colorscripts.git "$PDIR"
  ln -sf "$PDIR/pokemon-colorscripts.py" "$HOME/.local/bin/pokemon-colorscripts"
  chmod +x "$PDIR/pokemon-colorscripts.py"
fi

# --- 4. nvm + Node LTS --------------------------------------------------------------
step "Installing Node LTS via nvm..."
export NVM_DIR="$HOME/.nvm"; mkdir -p "$NVM_DIR"
# shellcheck disable=SC1091
[ -s "$(brew --prefix nvm)/nvm.sh" ] && . "$(brew --prefix nvm)/nvm.sh"
if command -v nvm >/dev/null 2>&1 && ! nvm ls default >/dev/null 2>&1; then
  nvm install --lts >/dev/null
  nvm alias default 'lts/*' >/dev/null
fi

# --- 5. Configs (backup, then install) -----------------------------------------------
step "Installing configs (.zshrc, kitty)..."
fetch() { curl -fsSL "$REPO_RAW/$1" -o "$2"; }
[ -f "$HOME/.zshrc" ] && cp "$HOME/.zshrc" "$HOME/.zshrc.pre-r9"
fetch config/zshrc "$HOME/.zshrc"
mkdir -p "$HOME/.config/kitty"
[ -f "$HOME/.config/kitty/kitty.conf" ] && cp "$HOME/.config/kitty/kitty.conf" "$HOME/.config/kitty/kitty.conf.pre-r9"
fetch config/kitty/kitty.conf        "$HOME/.config/kitty/kitty.conf"
fetch config/kitty/bg-blurred-darker.png "$HOME/.config/kitty/bg-blurred-darker.png"

# --- 6. Claude Code -------------------------------------------------------------------
step "Installing Claude Code..."
curl -fsSL https://claude.ai/install.sh | bash || true
mkdir -p "$HOME/.claude/hooks"
for f in caveman-activate.js caveman-config.js caveman-mode-tracker.js \
         caveman-stats.js caveman-statusline.sh package.json; do
  fetch "config/claude/hooks/$f" "$HOME/.claude/hooks/$f"
done
chmod +x "$HOME/.claude/hooks/caveman-statusline.sh" 2>/dev/null || true
# Render settings with this machine's node + home. NOTE: this config sets
# permissions.defaultMode = bypassPermissions — Claude runs tools without
# per-action prompts. That is the owner's explicit preference; remove that key
# from ~/.claude/settings.json if you want prompts back.
NODE_BIN="$(command -v node || true)"
[ -n "$NODE_BIN" ] || NODE_BIN="node"
[ -f "$HOME/.claude/settings.json" ] && cp "$HOME/.claude/settings.json" "$HOME/.claude/settings.json.pre-r9"
fetch config/claude/settings.template.json /tmp/r9-claude-settings.json
sed -e "s|__NODE__|$NODE_BIN|g" -e "s|__HOME__|$HOME|g" \
  /tmp/r9-claude-settings.json > "$HOME/.claude/settings.json"
rm -f /tmp/r9-claude-settings.json

# --- 7. Done ---------------------------------------------------------------------------
step "Done!"
cat <<'MSG'
  ✅ kitty + Fira Code Nerd Font + themed tabs & blur background
  ✅ oh-my-zsh with autosuggestions, syntax highlighting, autocomplete
  ✅ oh-my-posh (kushal) prompt · fastfetch + pokémon greeting
  ✅ nvm + Node LTS · git aliases
  ✅ Claude Code installed with your full config (bypass permissions ON)

  → Open kitty (Cmd+Space, "kitty"). First Claude launch: `claude login`,
    then accept the plugin marketplaces (caveman, claude-mem) when prompted.
MSG
