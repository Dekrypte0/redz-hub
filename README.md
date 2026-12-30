# Vanta Hub — Blox Fruits

GitHub-hosted hub loaded through Vanta's own compiler. Run `loader.lua` in Vanta;
it installs a hosted `loadstring`, shares one environment across modules and
redirects the hub's module fetches to this repo.

## Files

- `loader.lua` — bootstrap executed in Vanta (fetch, shim, cache-bust, load)
- `loaderdeobfuscated.lua` — hub loader: UI construction and feature wiring
- `core_clean.lua` — core logic (combat, quests, ESP, raids, misc)
- `ui.luau` — Vanta UI library (dark theme, tabs, dropdowns, sliders, toasts)
- `Icons.lua` — icon name → asset ID table
- `chest.lua` — chest module
- `ServerReporter.luau` — standalone server reporter (reference)

## Notes

- The loader compiles every module with the executor `loadstring`, strips UTF-8
  BOMs, and appends a per-boot nonce so stale closures are never reused.
- `GuideData` is never stubbed; broken bytecode-only modules fall back to lazy
  stubs except for quest data, which must stay real.
- Old Auto Farm hitting style is preserved: teleport-above target plus the
  seed-token `RE/RegisterHit` fast-attack path.
- UI: title `Vanta`, Discord `https://discord.gg/vez9CuaPGN`.
