#!/usr/bin/env python3
"""Opens parts of the running browser's interface and photographs each one.

    drive-ui.py <simulator id> <output folder>

Talks to the engine's own remote control (Marionette) on port 2828. The app
must have been started with -marionette.
"""

import json
import pathlib
import socket
import subprocess
import sys
import time

DEVICE, OUT = sys.argv[1], pathlib.Path(sys.argv[2])
failures = []


class Marionette:
    def __init__(self, seconds):
        end = time.time() + seconds
        while True:
            try:
                self.sock = socket.create_connection(("127.0.0.1", 2828), 5)
                self.sock.settimeout(180)
                self.receive()
                break
            except OSError:
                if time.time() > end:
                    raise
                time.sleep(2)
        self.last = 0

    def receive(self):
        size = b""
        while not size.endswith(b":"):
            byte = self.sock.recv(1)
            if not byte:
                raise ConnectionError("the browser closed the connection")
            size += byte
        left, data = int(size[:-1]), b""
        while len(data) < left:
            part = self.sock.recv(left - len(data))
            if not part:
                raise ConnectionError("the browser closed the connection")
            data += part
        return json.loads(data)

    def call(self, name, **params):
        self.last += 1
        message = json.dumps([0, self.last, name, params]).encode()
        self.sock.sendall(str(len(message)).encode() + b":" + message)
        _, _, error, result = self.receive()
        if error:
            raise RuntimeError(f"{error.get('error')}: {error.get('message')}")
        return result

    def run(self, script):
        script = "return (async () => {" + script + "\n})();"
        return self.call("WebDriver:ExecuteScript", script=script, args=[])["value"]


def photo(name):
    subprocess.run(
        ["xcrun", "simctl", "io", DEVICE, "screenshot", str(OUT / f"{name}.png")],
        check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def step(name, script, wait=4):
    try:
        print(f"{name}: {json.dumps(browser.run(script))}", flush=True)
        time.sleep(wait)
        photo(name)
    except Exception as error:  # keep going, one broken part must not hide others
        failures.append(name)
        print(f"{name}: FAILED {error}", flush=True)


browser = Marionette(240)
browser.call("WebDriver:NewSession", pageLoadStrategy="none")
browser.call("Marionette:SetContext", value="chrome")

step("1-page", """
  const b = gBrowser.selectedBrowser;
  return {url: b.currentURI.spec, title: b.contentTitle, remote: b.isRemoteBrowser,
          process: b.frameLoader?.remoteTab?.osPid, tabs: gBrowser.tabs.length,
          size: [innerWidth, innerHeight, devicePixelRatio], agent: navigator.userAgent};
""", 8)
step("2-app-menu", "document.getElementById('PanelUI-menu-button').click(); return PanelUI.panel?.state;")
step("3-search-engines", """
  PanelUI.hide();
  await new Promise(resolve => setTimeout(resolve, 1000));
  const button = document.querySelector('.searchmode-switcher');
  button?.click();
  const {SearchService} = ChromeUtils.importESModule(
    'moz-src:///toolkit/components/search/SearchService.sys.mjs');
  return {found: !!button, engines: (await SearchService.getVisibleEngines()).map(e => e.name)};
""")
step("4-settings", """
  for (const p of document.querySelectorAll('panel, menupopup')) p.hidePopup?.();
  openPreferences(); return gBrowser.tabs.length;
""", 10)
step("4-settings-home", "openPreferences('home'); return gBrowser.currentURI.spec;", 6)
step("4-settings-search", "openPreferences('search'); return gBrowser.currentURI.spec;", 6)
step("5-privacy-settings", "openPreferences('privacy'); return gBrowser.currentURI.spec;", 8)
step("6-addons", "BrowserAddonUI.openAddonsMgr(); return gBrowser.tabs.length;", 8)
step("7-customise", "gCustomizeMode.enter(); return true;", 8)
step("8-new-tab", "gCustomizeMode.exit(); BrowserCommands.openTab(); return gBrowser.tabs.length;", 8)
step("9-website", """
  gBrowser.selectedBrowser.fixupAndLoadURIString('https://www.wikipedia.org/',
    {triggeringPrincipal: Services.scriptSecurityManager.getSystemPrincipal()});
  return true;
""", 20)
step("9-website-after", "return {url: gBrowser.currentURI.spec, title: gBrowser.contentTitle};", 1)

print("UI RESULT: " + ("failed: " + ", ".join(failures) if failures else "every step ran"))
