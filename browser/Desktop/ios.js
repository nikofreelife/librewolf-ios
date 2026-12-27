/* This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/. */

// Settings the desktop interface needs on iPadOS. LibreWolf's own settings are
// applied later and take priority over these.

// iOS confines the page processes itself; this is the level its helper
// processes support.
pref("security.sandbox.content.level", 1);

// Keep a page process ready, since starting one is slow on iOS.
pref("dom.ipc.processPrelaunch.enabled", true);

// Finger-sized toolbar buttons and tabs.
pref("browser.uidensity", 2);

// iOS lets only the App Store install or update apps, and offers no way to
// ask whether this is the default browser.
pref("browser.shell.checkDefaultBrowser", false);
