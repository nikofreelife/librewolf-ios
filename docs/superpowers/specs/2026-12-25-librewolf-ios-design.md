# LibreWolf for iPadOS: design

**Goal.** A sideloadable LibreWolf for iPad that runs on Gecko, not WebKit, with LibreWolf's privacy defaults, uBlock Origin and a LibreWolf-like interface.

**Approach.** Build on Reynard, which already runs Gecko on iOS, and layer LibreWolf on top.

- *Running LibreWolf's desktop XUL interface on UIKit* was rejected: Gecko's iOS widget layer has no desktop chrome support.
- *Repackaging a prebuilt Reynard engine* was rejected: LibreWolf's C++ patches need a real engine build.

**Engine.** `librewolf/librewolf.cfg` is LibreWolf's own settings file. iOS has no autoconfig, so it is converted into compiled-in default prefs. LibreWolf's platform-independent patches live in `patches/zz-librewolf` and apply after Reynard's.

**App.**
- Cookies, site data and caches are cleared before Gecko starts, so clearing also happens when iPadOS killed the app. Sites on the exception list and extension storage are kept.
- uBlock Origin is bundled as Mozilla's signed package and installed on first launch, also for private tabs. If the user removes it, it stays removed.
- On iPad the tab strip sits above the toolbar and is always visible. The toolbar has a shield button, uBlock Origin and an application menu.
- A LibreWolf settings page mirrors the desktop preference pane where the option exists on iOS.

**Not included.** `userChrome.css`, the updater, Sync, DRM, desktop integration, and LibreWolf's per-site WebGL, canvas and JIT prompts, whose interface exists only in desktop Firefox.

**Verification.** CI checks the package contents. Behaviour on a device has to be tested by hand.
