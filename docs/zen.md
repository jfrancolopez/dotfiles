# Zen on Omarchy

## Restore on a fresh install

Open Zen once to create a profile, then quit it completely. In a new terminal run:

```bash
dotfiles zen apply
```

Reopen Zen and check `about:keyboard` and the left sidebar. The snapshot
includes 18 shortcuts, a collapsed left sidebar and a separate normal address
bar. Full compact mode at startup is off; when toggled on, it hides both bars.
Applying is manual. Bootstrap and updates leave existing browser profiles alone.
If the helper reports a profile in use, quit Zen and let it finish closing.
A `lock` link can survive a reboot. On Omarchy the helper checks the actual
`.parentlock` record lock with `flock --fcntl` when it sees Zen's `host:+PID`
link. Leave both files in place.

## Capture from a configured computer

Bootstrap installs Zen and Chrome and selects Zen. Existing machines keep
their choice on ordinary updates. Check with `omarchy default browser`;
change with `omarchy default browser zen`. Alt+B uses the default except
on NOX, which has a deliberate Brave override.

Zen 1.28b stores overrides from `about:keyboard` in `customKeys.json`.
The old `zen-keyboard-shortcuts.json` is a one-time migration input. Open
the old profile with current Zen and verify the shortcuts first.

1. Quit Zen after changing shortcuts or the layout. Run `dotfiles zen save`
   before reopening it. For shortcuts alone use `dotfiles zen capture-keys`.
2. Review `git diff -- stow/os-omarchy/zen` from the checkout, commit and
   push. Save reads seven sidebar and compact-mode booleans from `prefs.js`
   and the shortcut overrides from `customKeys.json`. The normal URL bar
   preference is maintained separately in the shared `user.js`. Never commit
   the profile, `prefs.js`, credentials, browsing history or account data.
3. After pulling on a destination, follow the restore steps above.
   For multiple installations, pass the **Root Directory** from
   `about:profiles`, e.g. `dotfiles zen apply "/path/to/Zen Profile"`.

Changes to existing files require confirmation and are backed up under
`~/.dotfiles-backup/zen.*`. Apply replaces shortcut overrides and merges
the shared preferences into `user.js`, keeping unrelated lines. Zen
reapplies these preferences on startup. To
undo, quit Zen, restore backups or remove newly installed files, then reset
affected preferences in `about:config`. Use browser Sync for private data.
