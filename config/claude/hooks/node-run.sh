#!/bin/bash
# Resolve node at RUNTIME and run the hook script passed as $1.
#
# Why this exists: install.sh used to bake `command -v node` into
# ~/.claude/settings.json. On a fresh Mac that resolves to an nvm path like
# ~/.nvm/versions/node/v22.x.x/bin/node, so the moment that version is pruned or
# switched away from, every hook dies. Resolving here keeps settings.json
# version-agnostic.
#
# Exits 0 when no node can be found: a non-zero hook exit paints a red error on
# every single Claude session, which is worse than a missing caveman badge.

find_node() {
  # Cheap paths first, then pay for sourcing nvm.
  for c in /opt/homebrew/bin/node /usr/local/bin/node "$HOME/.local/bin/node"; do
    [ -x "$c" ] && { echo "$c"; return 0; }
  done
  if command -v node >/dev/null 2>&1; then command -v node; return 0; fi
  # Newest nvm-managed node, without sourcing nvm.sh.
  local n
  n=$(ls -d "$HOME"/.nvm/versions/node/*/bin/node 2>/dev/null | sort -V | tail -1)
  [ -n "$n" ] && [ -x "$n" ] && { echo "$n"; return 0; }
  return 1
}

NODE_BIN="$(find_node)" || exit 0
exec "$NODE_BIN" "$@"
