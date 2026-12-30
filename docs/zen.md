# Zen on Omarchy

## Restore on a fresh install

Launch Zen once and quit all Zen windows. Run:

```bash
omarchy default browser
~/dotfiles/scripts/zen-profile apply
```

Reopen Zen and check `about:keyboard`. The shared `user.js` sets compact
startup and normal address bar behavior. Shortcuts transfer only after a
source computer has contributed its `customKeys.json` as described below.
If the helper reports a locked profile, quit Zen and let it finish closing.
Never remove a live browser lock.

## Capture from a configured computer

Bootstrap installs Zen and Chrome and selects Zen. Existing machines keep
their choice on ordinary updates. Check with `omarchy default browser`;
change with `omarchy default browser zen`. Alt+B uses the default except
on NOX, which has a deliberate Brave override.

Zen 1.28b stores overrides from `about:keyboard` in `customKeys.json`.
The old `zen-keyboard-shortcuts.json` is a one-time migration input. Open
the old profile with current Zen and verify the shortcuts first.

1. On the configured computer, quit Zen and run `scripts/zen-profile capture-keys`
   from the checkout. Inspect the new file under
   `stow/os-omarchy/zen/.config/dotfiles/zen/` before committing it.
2. For other preferences, compare `about:config` on the source computer
   and add only desired portable `user_pref` lines to the adjacent `user.js`.
   The starter file uses Lux's normal address bar and compact startup.
   Never commit `prefs.js`, a whole profile, account data or browsing history.
3. After pulling on each destination, follow the restore instructions
   above. Check the printed path. If there are multiple
   installations, pass the **Root Directory** from `about:profiles` as a
   quoted second argument to either command.

This is an explicit snapshot. Repeat apply after changes; it replaces whole
files with confirmation and a private backup when different. Merge local
`user.js` settings first. Zen reapplies these preferences on startup. To
undo, quit Zen, restore backups or remove newly installed files, then reset
affected preferences in `about:config`. Use browser Sync for private data.
