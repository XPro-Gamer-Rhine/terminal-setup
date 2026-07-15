# terminal-setup — Rhine's Mac terminal, one line

Full terminal environment on a fresh MacBook with a single command:

```bash
curl -fsSL https://raw.githubusercontent.com/XPro-Gamer-Rhine/terminal-setup/main/install.sh | bash
```

## What you get

| Piece | Details |
|---|---|
| **kitty** | Fira Code SemiBold, blur wallpaper background, custom powerline tabs, 60% opacity |
| **Fira Code Nerd Font** | installed system-wide (default font of the whole setup) |
| **oh-my-zsh** | + zsh-autosuggestions · zsh-syntax-highlighting · fast-syntax-highlighting · zsh-autocomplete |
| **oh-my-posh** | kushal theme |
| **fastfetch + pokémon** | random Pokémon system greeting on every new shell (`cls` re-rolls) |
| **git aliases** | `gs gp gl gco gd ga gc gb gf gfa gph gpd …` |
| **nvm + Node LTS** | default alias set |
| **Claude Code** | native install + full personal config: model, hooks, status line, plugins, `bypassPermissions` |

Idempotent — re-run any time; existing `.zshrc`, `kitty.conf` and Claude
settings are backed up as `*.pre-r9` first.

⚠️ The Claude config ships with `permissions.defaultMode: bypassPermissions`
(no per-tool prompts). That's the owner's own preference for their machines —
delete that key from `~/.claude/settings.json` if you want prompts.

After install: open **kitty**, run `claude login` once, and accept the plugin
marketplaces (caveman, claude-mem) on first Claude launch.

© Rhineul Islam
