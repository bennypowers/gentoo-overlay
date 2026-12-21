---
name: migrate-xdg
description: Split pi's agent directory from the ~/.pi/agent dotdir into XDG base directories (config, state, cache), and patch installed extensions that hardcode those paths. Use when moving pi off ~/.pi, after installing a build with XDG path patches, or when ~/.pi/agent still exists alongside $XDG_CONFIG_HOME/pi.
---

# Migrate pi to XDG base directories

Relocates and *splits* the agent dir: config stays config, sessions/auth/git become state,
rebuildable caches become cache. Idempotent and guarded; safe to re-run. A live pi may
recreate a stray `~/.pi/agent` entry mid-run (settings saves, in-flight session appends);
re-run this skill afterwards to sweep it, then restart pi.

## Precondition: the build must expose the XDG getters

The migration only makes sense on a build whose path API resolves XDG dirs (upstream patch or
downstream ebuild patch). On an unpatched build pi keeps reading `~/.pi/agent`, so moving the
tree would strand it.

Before touching anything, confirm the build the running pi loaded actually exports
`getDataDir` and `getCacheDir` (locate the install via `command -v pi` / `readlink -f`, or
import the package and check `typeof`). If either is missing, bail and say the build has
nothing to migrate to.

## Resolve roots

```sh
LEGACY="$HOME/.pi/agent"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}/pi"
ST="${XDG_STATE_HOME:-$HOME/.local/state}/pi"
CA="${XDG_CACHE_HOME:-$HOME/.cache}/pi"
```

If `$LEGACY` does not exist and `$CFG/agent` does, migration is already done — stop.

## Move

```sh
mkdir -p "$CFG/agent" "$ST" "$CA"

# state: persistent, not config
for item in sessions auth.json git crashes.json; do
  [ -e "$LEGACY/$item" ] && mv "$LEGACY/$item" "$ST/"
done

# cache: rebuildable
for item in mcp-cache.json mcp-npx-cache.json mcp-last-seen-version.json web-search-cache npm; do
  [ -e "$LEGACY/$item" ] && mv "$LEGACY/$item" "$CA/"
done

# remainder is config
for item in "$LEGACY"/* "$LEGACY"/.[!.]*; do
  [ -e "$item" ] && mv "$item" "$CFG/agent/"
done
rmdir "$LEGACY" 2>/dev/null || true
rmdir "$HOME/.pi" 2>/dev/null || true
```

## Strip machine-written keys from settings.json

Only if `$CFG/agent/settings.json` exists and jq is available:

```sh
jq 'del(.lastChangelogVersion, .extensionChangelogVersions, .deviceId, .trackingId, .hideThinkingBlock, .radiusIntroShown)' \
  "$CFG/agent/settings.json" > "$CFG/agent/settings.json.tmp" \
  && mv "$CFG/agent/settings.json.tmp" "$CFG/agent/settings.json"
```

## Verify

- `ls "$ST"` shows sessions/auth.json; `ls "$CA"` shows caches; `ls "$CFG/agent"` shows settings.json/themes/extensions.
- Start pi; confirm sessions resume and `pi` writes new sessions under `$ST/sessions`.
- If `~/.pi/agent` reappeared, re-run the skill, then restart pi.

## Patch installed extensions in place

Extensions live under the agent dir (`npm/node_modules/*/` and `extensions/*.ts`) and are not
managed by the package manager, so they keep whatever path logic they shipped with. Scan them
for hardcoded dir construction — `XDG_CONFIG_HOME`, `.config/pi`, `join(homedir(), ".pi"`,
or local `xdg*`/`getConfigDir`-shaped helpers — and rewrite each to the build's getters
(`getConfigDir`/`getStateDir`/`getCacheDir`/`getDataDir`, imported from the pi package the
extension already imports from; add the import if absent).

Rules:
- Read each match before rewriting; replace the *computation*, not unrelated string literals.
- Skip anything already calling the getters (idempotent).
- Patch the compiled output that actually runs (dist/), not just sources, when both exist.
- Never patch node_modules internals of dependencies; only the extension's own files.

**Re-run this skill after every extension update** — node_modules is replaced wholesale, so
patches do not survive an update. Say so when you patch.

## Rollback

Move the three roots back into `$HOME/.pi/agent` in reverse order; the legacy path is still
honored by builds without the XDG patches.