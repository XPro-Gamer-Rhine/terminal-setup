# terminal-setup — Rhine's Mac terminal, one line

Full terminal environment on a fresh MacBook with a single command:

```bash
curl -fsSL https://raw.githubusercontent.com/XPro-Gamer-Rhine/terminal-setup/main/install.sh | bash
```

## What you get

| Piece | Details |
|---|---|
| **Homebrew** | installed first, so `brew install <anything>` works right after |
| **zsh** | set as the default login shell (`chsh`), not just assumed |
| **kitty** | FiraCode Nerd Font Mono SemiBold, blur wallpaper background, custom powerline tabs, 60% opacity, window pinned to 1470×890 · `kitty`/`kitten` linked onto PATH |
| **Fira Code Nerd Font** | required for the prompt + fastfetch glyphs |
| **oh-my-zsh** | zsh-autosuggestions · fast-syntax-highlighting · zsh-autocomplete · zsh-completions, plus bundled `git gh brew npm node docker docker-compose macos colored-man-pages command-not-found extract sudo copypath copyfile copybuffer dirhistory jsontools safe-paste` |
| **CLI tools** | **eza** (`ls ll la lt` — icons, git column, tree view) · **zoxide** (`z <dir>`) · **fzf** (`^T` files, `⌥C` dirs) · **bat** (highlighted `catp`, colour man pages) |
| **oh-my-posh** | kushal theme, **pinned in this repo** at `config/oh-my-posh/kushal.omp.json` |
| **fastfetch + pokémon** | random Pokémon system greeting on every new shell (`cls` re-rolls, `NO_POKEFETCH=1` skips) |
| **git aliases** | `gs gp gl gco gd ga gc gb gf gfa gph gpd gpdv gpo gr cls k3 k5 …` |
| **nvm + Node** | latest is the default; LTS also installed; switch freely |
| **Claude Code** | native install + full personal config: model, hooks, status line, plugins, `bypassPermissions` |

## Node versions

Default is the **latest** Node release. LTS is installed alongside it, so you can
switch immediately:

```bash
nvm use --lts          # switch this shell to LTS
nvm use 20             # switch this shell to Node 20
nvm install 18         # add another version
nvm ls                 # what's installed
dn 20                  # make 20 the default for new shells (alias for nvm alias default)
udn                    # go back to the default
```

## Re-running

Idempotent — re-run any time. zsh plugins are refreshed from upstream rather
than left frozen at their first-install commit. Your **first-ever** `.zshrc`,
`kitty.conf` and Claude `settings.json` are preserved as `*.pre-r9` and never
overwritten; every run also drops a timestamped `*.bak`.

The installer ends with a verification pass and tells you exactly what failed
instead of printing a success banner regardless.

## If the kitty background is not transparent

`background_opacity` is read **only when an OS window is created**, and macOS
drops per-window alpha entirely under one accessibility setting. In order:

1. **Cmd+Q kitty and reopen it** — closing the window is not enough.
2. System Settings → Accessibility → Display → **Reduce transparency OFF**.
3. `grep background_opacity ~/.config/kitty/kitty.conf` should print `0.6`. If
   it prints nothing, the config never landed — re-run the installer.

Only cells whose background matches the default `background` colour are made
transparent; that is why the oh-my-posh prompt and fastfetch panel stay solid.

## Manual steps it can't do for you

- **Password prompt** — Homebrew and `chsh` need admin; you're asked once, up front.
- **Xcode Command Line Tools** — a GUI dialog; click Install. The script waits
  (up to 30 min) and then tells you what to do rather than hanging forever.
- **`claude login`** — run once on first Claude launch.

⚠️ The Claude config ships with `permissions.defaultMode: bypassPermissions`
(no per-tool prompts). That's the owner's own preference for their machines —
delete that key from `~/.claude/settings.json` if you want prompts.

© Rhineul Islam
