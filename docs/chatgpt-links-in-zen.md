# ChatGPT links in Zen

On Fornax, ChatGPT remains an Omarchy Chromium web app, launched by
`Super+Shift+A` or its application launcher. A small Chromium extension detects
external tabs opened from `chatgpt.com` and hands their URLs to the system
browser, which is Zen. If the handoff fails, the Chromium tab is left open.

The extension is loaded from the profile's `chromium-flags.conf`. Its native
messaging helper accepts only HTTP(S) URLs from the extension's fixed ID and
uses `xdg-open`, so the machine's normal browser handler chooses Zen.

After applying the Fornax stow layer, fully quit Chromium and reopen ChatGPT
once so Chromium loads the extension. Links already open in existing Chromium
windows are not affected until that restart.
