# Redz Hub — Vanta Hosted Loader

Run `loader.lua` in Vanta. It installs our own `loadstring` (backed by Vanta's
native Luau compiler) and redirects the hub's module fetches to this repo, so
the deobfuscated sources stay modular and nothing has to be inlined.

## Files

- `loader.lua` — single-file bootstrap to execute (4 KB)
- `loaderdeobfuscated.lua` — original deobfuscated loader
- `core_clean.lua` — core with `ServerReporter` embedded
- `ui.luau` — UI library
- `Icons.lua` — icon asset ID table
- `chest.lua` — chest module
- `ServerReporter.luau` — standalone server reporter (reference)
- `Redz_NoLoadstring.lua` — optional fully inlined build with zero `loadstring` calls

## Redirects

| Original URL | Repo file |
| --- | --- |
| `scriptpastebin/Blox-Fruits/.../core.luau` | `core_clean.lua` |
| `bloxfruitsnokey/Redz/.../Redz/ui.luau` | `ui.luau` |
| `bloxfruitsnokey/Redz/.../Redz/Utils/Icons.lua` | `Icons.lua` |
| `bloxfruitsnokey/Redz/.../Chest` | `chest.lua` |
