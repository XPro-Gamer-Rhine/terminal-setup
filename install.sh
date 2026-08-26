#!/bin/bash
# Rhine's terminal — one-line new-Mac bootstrap.
#
#   curl -fsSL https://raw.githubusercontent.com/XPro-Gamer-Rhine/terminal-setup/main/install.sh | bash
#
# Installs and configures, idempotently (safe to re-run), in dependency order:
#   Xcode CLT → Homebrew → zsh as default login shell → brew packages →
#   kitty + Fira Code Nerd Font → oh-my-zsh + plugins → oh-my-posh (vendored
#   kushal theme) → pokemon-colorscripts → nvm + Node → configs → Claude Code
#
# Existing ~/.zshrc / kitty.conf / Claude settings are backed up: the first-ever
# original is kept as *.pre-r9 and never overwritten; each run also drops a
# timestamped copy.
set -euo pipefail

REPO_RAW="https://raw.githubusercontent.com/XPro-Gamer-Rhine/terminal-setup/main"
step() { printf '\n\033[1;35m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m  ! %s\033[0m\n' "$*"; }

# --- 0. Xcode Command Line Tools (git lives here) ------------------------------
if ! xcode-select -p >/dev/null 2>&1; then
  step "Installing Xcode Command Line Tools (a dialog will pop up — click Install)..."
  xcode-select --install || true
  n=0
  # Poll xcode-select only; calling git/clang here would re-trigger the install
  # dialog on every iteration.
  until xcode-select -p >/dev/null 2>&1; do
    n=$((n + 1))
    if [ "$n" -ge 180 ]; then   # 30 min
      warn "Command Line Tools still not installed after 30 min."
      warn "Run 'xcode-select --install', finish the dialog, then re-run this script."
      exit 1
    fi
    sleep 10
  done
fi

# --- 0b. Prime sudo ------------------------------------------------------------
# Homebrew's installer and `chsh`/`/etc/shells` need root. Under `curl | bash`
# stdin is the script, but sudo reads the password from /dev/tty, so prompting
# works — as long as we do NOT hand Homebrew NONINTERACTIVE=1 with a cold
# timestamp (that makes it use `sudo -n`, which fails outright on a fresh Mac).
# Prime the timestamp once here, then the rest of the run is unattended.
SUDO_OK=0
if sudo -n true 2>/dev/null; then
  SUDO_OK=1
elif [ -r /dev/tty ] && sudo -v </dev/tty 2>/dev/null; then
  SUDO_OK=1
  # Keep the timestamp warm for the length of the run; kill it on exit.
  ( while true; do sudo -n true 2>/dev/null || exit; sleep 50; done ) &
  SUDO_KEEPALIVE=$!
  trap 'kill "$SUDO_KEEPALIVE" 2>/dev/null || true' EXIT
else
  warn "No admin access available — Homebrew install and shell change may be skipped."
fi

# --- 1. Homebrew ----------------------------------------------------------------
if ! command -v brew >/dev/null 2>&1; then
  step "Installing Homebrew..."
  if [ "$SUDO_OK" = 1 ]; then
    NONINTERACTIVE=1 /bin/bash -c \
      "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  else
    /bin/bash -c \
      "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" \
      </dev/tty || warn "Homebrew install failed."
  fi
fi
# Put brew on PATH for the rest of THIS script.
for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
  [ -x "$b" ] && eval "$("$b" shellenv)" && break
done

# --- 1b. zsh as the default login shell -----------------------------------------
# macOS 10.15+ ships zsh 5.9 at /bin/zsh and it is already listed in /etc/shells,
# so no formula and no /etc/shells edit are needed. A Mac set up via Migration
# Assistant can still carry a /bin/bash UserShell, which is what this fixes.
ZSH_BIN=/bin/zsh
CUR_USER="$(id -un)"
CUR_SHELL="$(dscl . -read "/Users/$CUR_USER" UserShell 2>/dev/null | awk '{print $2}')"
if [ "$CUR_SHELL" != "$ZSH_BIN" ]; then
  step "Setting $ZSH_BIN as the default login shell (was ${CUR_SHELL:-unknown})..."
  grep -qxF "$ZSH_BIN" /etc/shells 2>/dev/null || \
    echo "$ZSH_BIN" | sudo tee -a /etc/shells >/dev/null || true
  sudo chsh -s "$ZSH_BIN" "$CUR_USER" 2>/dev/null \
    || chsh -s "$ZSH_BIN" 2>/dev/null \
    || warn "Could not change the login shell. Run: chsh -s $ZSH_BIN"
fi

# --- 2. brew packages ------------------------------------------------------------
step "Installing packages (git, gh, fastfetch, eza, zoxide, fzf, bat, oh-my-posh)..."
# One at a time: a single failing bottle must not take the others down with it.
#   eza    - ls replacement, powers the ls/ll/la/lt aliases in .zshrc
#   zoxide - backs the `z` jump command (oh-my-zsh zoxide plugin)
#   fzf    - backs ctrl-T / alt-C / ctrl-R pickers (oh-my-zsh fzf plugin)
#   bat    - syntax-highlighted cat + man pager
# The three tool-backed plugins print a "not found, please install it" line on
# every new shell if their binary is missing, so they are installed together.
for f in git gh fastfetch eza zoxide fzf bat; do brew install --quiet "$f" || true; done
brew install --quiet oh-my-posh \
  || brew install --quiet jandedobbeleer/oh-my-posh/oh-my-posh \
  || warn "oh-my-posh install failed."

step "Installing kitty + Fira Code Nerd Font..."
# Casks are installed separately and failure-tolerantly: re-runs legitimately
# fail with "already exists" (fonts) or "It seems there is already an App"
# (kitty), and under `set -e` that would abort everything below.
brew install --cask --quiet kitty 2>/dev/null \
  || brew install --cask --quiet --adopt kitty 2>/dev/null \
  || [ -d /Applications/kitty.app ] \
  || warn "kitty install failed."
brew install --cask --quiet font-fira-code-nerd-font 2>/dev/null \
  || ls "$HOME/Library/Fonts"/FiraCodeNerdFont* >/dev/null 2>&1 \
  || warn "Fira Code Nerd Font install failed — prompt glyphs will not render."

# kitty's CLI is inside the .app bundle and is not on PATH; link it.
mkdir -p "$HOME/.local/bin"
if [ -x /Applications/kitty.app/Contents/MacOS/kitty ]; then
  ln -sf /Applications/kitty.app/Contents/MacOS/kitty  "$HOME/.local/bin/kitty"
  ln -sf /Applications/kitty.app/Contents/MacOS/kitten "$HOME/.local/bin/kitten"
fi

# --- 3. oh-my-zsh + plugins -------------------------------------------------------
if [ ! -d "$HOME/.oh-my-zsh" ]; then
  step "Installing oh-my-zsh..."
  RUNZSH=no KEEP_ZSHRC=yes CHSH=no sh -c \
    "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
fi
ZSH_CUSTOM="$HOME/.oh-my-zsh/custom"
mkdir -p "$ZSH_CUSTOM/plugins"
# Clone, or refresh an existing clone so re-runs actually pick up upstream fixes.
# A plugin counts as installed only when its entry point is on disk. A bare or
# half-written directory still makes oh-my-zsh print
# "[oh-my-zsh] plugin '<name>' not found" on every new shell.
plugin_ok() { [ -f "$ZSH_CUSTOM/plugins/$2/$2.plugin.zsh" ]; }
clone() {
  local dest="$ZSH_CUSTOM/plugins/$2"
  if [ -d "$dest/.git" ] && plugin_ok "$@"; then
    git -C "$dest" fetch --quiet --depth 1 origin HEAD 2>/dev/null \
      && git -C "$dest" reset --hard --quiet FETCH_HEAD 2>/dev/null \
      || printf '  (could not update %s, keeping existing copy)\n' "$2"
  else
    # Anything already there is broken (interrupted clone, empty dir) - a plain
    # `git clone` into it would fail with "already exists and is not empty".
    rm -rf "$dest"
    git clone --quiet --depth 1 "$1" "$dest" 2>/dev/null || {
      # A shallow clone can fail on a flaky link or a server that refuses it;
      # a full clone often still works.
      rm -rf "$dest"
      git clone --quiet "$1" "$dest" 2>/dev/null || warn "clone failed: $2"
    }
  fi
  plugin_ok "$@" || warn "$2 is still missing after install - it will be skipped."
  return 0
}
step "Installing zsh plugins..."
clone https://github.com/zsh-users/zsh-autosuggestions              zsh-autosuggestions
clone https://github.com/zdharma-continuum/fast-syntax-highlighting fast-syntax-highlighting
clone https://github.com/marlonrichert/zsh-autocomplete             zsh-autocomplete
clone https://github.com/zsh-users/zsh-completions                  zsh-completions
# NOTE: zsh-syntax-highlighting is deliberately NOT installed. It and
# fast-syntax-highlighting define the same _zsh_highlight* functions; loading
# both means the second one silently wins. f-sy-h is the one that produces the
# colours this setup expects.
rm -rf "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting" 2>/dev/null || true

# --- 4. oh-my-posh theme (vendored) -----------------------------------------------
step "Installing oh-my-posh kushal theme..."
mkdir -p "$HOME/.config/oh-my-posh"
# Pinned in this repo rather than read from $(brew --prefix oh-my-posh)/themes:
# that path only exists for the brew formula, and `brew --prefix` returns a path
# with exit 0 even when the formula is absent — so a miss produced a silently
# bare prompt.
curl -fsSL "$REPO_RAW/config/oh-my-posh/kushal.omp.json" \
  -o "$HOME/.config/oh-my-posh/kushal.omp.json" \
  || warn "Could not fetch the kushal theme."

# --- 5. pokemon-colorscripts (shell greeting sprites) ------------------------------
if [ ! -x "$HOME/.local/bin/pokemon-colorscripts" ]; then
  step "Installing pokemon-colorscripts..."
  PDIR="$HOME/.local/share/pokemon-colorscripts"
  mkdir -p "$HOME/.local/bin" "$HOME/.local/share"
  [ -d "$PDIR" ] || git clone --quiet --depth 1 \
    https://gitlab.com/phoneybadger/pokemon-colorscripts.git "$PDIR" || true
  if [ -f "$PDIR/pokemon-colorscripts.py" ]; then
    chmod +x "$PDIR/pokemon-colorscripts.py"
    ln -sf "$PDIR/pokemon-colorscripts.py" "$HOME/.local/bin/pokemon-colorscripts"
  fi
fi

# --- 6. nvm + Node ------------------------------------------------------------------
# Installed via nvm's own installer, NOT `brew install nvm`: brew puts nvm.sh in
# $(brew --prefix nvm)/nvm.sh and never creates ~/.nvm/nvm.sh, so the shipped
# .zshrc could not find it and `nvm` did not exist in any new shell.
# PROFILE=/dev/null stops nvm appending its own block to the .zshrc we install.
step "Installing nvm..."
export NVM_DIR="$HOME/.nvm"
mkdir -p "$NVM_DIR"
if [ ! -s "$NVM_DIR/nvm.sh" ]; then
  PROFILE=/dev/null bash -c \
    "$(curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.7/install.sh)" \
    || warn "nvm install failed."
fi
# shellcheck disable=SC1091
[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"
if command -v nvm >/dev/null 2>&1; then
  step "Installing Node (latest + LTS, default = latest)..."
  nvm install node    >/dev/null 2>&1 || warn "Could not install latest Node."
  nvm install --lts   >/dev/null 2>&1 || warn "Could not install Node LTS."
  # Default to the latest release; `nvm use --lts` / `nvm use <version>` switch
  # freely, and `dn <version>` re-points the default.
  nvm alias default node >/dev/null 2>&1 || true
fi

# --- 7. Configs (backup, then install) -----------------------------------------------
step "Installing configs (.zshrc, kitty)..."
fetch() { curl -fsSL "$REPO_RAW/$1" -o "$2"; }
# Keep the very first original forever; add a timestamped copy each run.
backup() {
  [ -f "$1" ] || return 0
  [ -f "$1.pre-r9" ] || cp "$1" "$1.pre-r9"
  cp "$1" "$1.$(date +%Y%m%d-%H%M%S).bak"
  return 0
}
backup "$HOME/.zshrc"
fetch config/zshrc "$HOME/.zshrc"
mkdir -p "$HOME/.config/kitty"
backup "$HOME/.config/kitty/kitty.conf"
fetch config/kitty/kitty.conf            "$HOME/.config/kitty/kitty.conf"
# 240 KB binary — a failure here must not abort the rest of the run.
fetch config/kitty/bg-blurred-darker.png "$HOME/.config/kitty/bg-blurred-darker.png" \
  || warn "kitty background image did not download; the window will be plain black."

# kitty.conf now pins the window size, but kitty only honours that when its
# cached geometry is out of the way. Drop the stale cache so the new
# initial_window_width/height take effect on the next launch.
rm -f "$HOME/Library/Caches/kitty/main.json" 2>/dev/null || true

# --- 8. Claude Code -------------------------------------------------------------------
step "Installing Claude Code..."
CLAUDE_OK=0
if curl -fsSL https://claude.ai/install.sh | bash; then
  CLAUDE_OK=1
else
  warn "Claude Code install failed."
fi
mkdir -p "$HOME/.claude/hooks"
for f in caveman-activate.js caveman-config.js caveman-mode-tracker.js \
         caveman-stats.js caveman-statusline.sh node-run.sh package.json; do
  fetch "config/claude/hooks/$f" "$HOME/.claude/hooks/$f" || warn "could not fetch $f"
done
chmod +x "$HOME/.claude/hooks/caveman-statusline.sh" "$HOME/.claude/hooks/node-run.sh" 2>/dev/null || true

# Render settings with this machine's $HOME. Hooks are invoked through
# node-run.sh, which resolves node at RUNTIME — baking in an nvm path pins the
# hooks to one Node version and breaks them the moment that version is pruned.
#
# NOTE: this config sets permissions.defaultMode = bypassPermissions — Claude
# runs tools without per-action prompts. That is the owner's explicit
# preference; remove that key from ~/.claude/settings.json to get prompts back.
backup "$HOME/.claude/settings.json"
if fetch config/claude/settings.template.json "$HOME/.claude/settings.json.tmpl"; then
  sed -e "s|__HOME__|$HOME|g" \
    "$HOME/.claude/settings.json.tmpl" > "$HOME/.claude/settings.json"
  rm -f "$HOME/.claude/settings.json.tmpl"
fi

# --- 9. Verify --------------------------------------------------------------------------
step "Verifying install..."
MISSING=""
need_cmd()  { command -v "$1" >/dev/null 2>&1 || MISSING="$MISSING
  ✗ command not found: $1"; return 0; }
need_path() { [ -e "$1" ] || MISSING="$MISSING
  ✗ missing: $1"; return 0; }

need_cmd brew
need_cmd git
need_cmd fastfetch
need_cmd oh-my-posh
need_path /Applications/kitty.app
need_path "$HOME/.oh-my-zsh"
for p in zsh-autosuggestions fast-syntax-highlighting zsh-autocomplete zsh-completions; do
  need_path "$ZSH_CUSTOM/plugins/$p/$p.plugin.zsh"
done
need_cmd eza
need_cmd zoxide
need_cmd fzf
need_cmd bat
need_path "$HOME/.config/oh-my-posh/kushal.omp.json"
need_path "$HOME/.nvm/nvm.sh"
need_path "$HOME/.zshrc"
need_path "$HOME/.config/kitty/kitty.conf"
need_path "$HOME/.config/kitty/bg-blurred-darker.png"
need_path "$HOME/.local/bin/pokemon-colorscripts"
ls "$HOME/Library/Fonts"/FiraCodeNerdFont* >/dev/null 2>&1 \
  || MISSING="$MISSING
  ✗ Fira Code Nerd Font not installed (prompt glyphs will be blank)"
[ "$CLAUDE_OK" = 1 ] || MISSING="$MISSING
  ✗ Claude Code did not install"

# --- 10. Done ----------------------------------------------------------------------------
if [ -n "$MISSING" ]; then
  printf '\n\033[1;31m==> Finished with problems:\033[0m%s\n' "$MISSING"
  printf '\nRe-run the installer to retry — it is safe to run again.\n'
else
  step "Done!"
fi
cat <<'MSG'
  ✅ zsh set as the default login shell
  ✅ Homebrew (use `brew install <app>` for everything else)
  ✅ kitty + Fira Code Nerd Font + themed tabs & blur background
  ✅ oh-my-zsh: autosuggestions, fast-syntax-highlighting, autocomplete,
       zsh-completions, plus bundled git/gh/brew/npm/node/docker/macos,
       colored-man-pages, command-not-found, extract, sudo (ESC ESC),
       copypath/copyfile/copybuffer, dirhistory, jsontools, safe-paste
  ✅ eza (ls · ll · la · lt tree view) · zoxide (`z dir`) · fzf (^T ^R ⌥C) · bat
  ✅ oh-my-posh (kushal, pinned in this repo) · fastfetch + pokémon greeting
  ✅ nvm + Node — default is latest, LTS also installed
       nvm use --lts · nvm use 20 · nvm install 18 · dn <ver> (set default)
  ✅ git aliases (gs gp gl gco gd ga gc gb gf gfa gph gpd gpdv …)
  ✅ Claude Code with the full config (bypass permissions ON)

  → Fully quit kitty (Cmd+Q, not just close the window) and reopen it —
    window size and background opacity are only read when kitty starts.
    If the background is still solid, turn OFF
    System Settings > Accessibility > Display > Reduce transparency.
    First Claude launch: run `claude login`.
MSG
