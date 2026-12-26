# LibreWolf for iPadOS (unofficial)

A port of [LibreWolf](https://librewolf.net)'s privacy settings, engine patches and interface to iPadOS and iOS. It runs on **Gecko**, not WebKit, using the iOS port from [Reynard](https://github.com/minh-ton/reynard-browser).

This is not made or endorsed by the LibreWolf or Reynard projects. Please report problems here, not to them.

## What it does

- LibreWolf's settings, compiled into the engine: fingerprinting resistance, strict tracking protection, HTTPS-only mode, telemetry locked off
- Cookies, site data and caches cleared between sessions, with per-site exceptions
- uBlock Origin included and allowed in private tabs
- Tabs above the toolbar on iPad, with a shield button, uBlock Origin button and application menu

## Installing with Sideloadly

Needs iPadOS or iOS 17.4 or later.

1. Drag `LibreWolf.ipa` into Sideloadly.
2. Under **Advanced Options**, make sure app extensions are **not** removed. Gecko runs its web and graphics processes in one, so the browser cannot work without it.
3. Install, then trust your certificate under **Settings > General > VPN & Device Management**.

No JIT setup is needed. The engine is built with SpiderMonkey's portable baseline interpreter, which is made for systems that do not allow JIT. Pages that run a lot of JavaScript, such as web apps and games, are still much slower than in Safari.

## Building

GitHub Actions builds everything. Run **Build engine** first (hours, only needed when `patches/` changes), then **Build app**.

After changing `librewolf/librewolf.cfg` or `librewolf/ios-overrides.json`, regenerate the preference patch with `librewolf/update-prefs-patch.mjs`.

## Licences

The app is [GPLv3](LICENSE), like Reynard. `patches/` and `librewolf/` are [MPL 2.0](LICENSE.firefox), like Firefox and LibreWolf. uBlock Origin is GPLv3.
