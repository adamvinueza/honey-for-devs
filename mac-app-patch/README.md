# Honey for Mac: OpenCode v2 patch

Applies the OpenCode v2 scanner fix to an installed Honey for Mac bundle.

## Why

The Mac app's bundled `bin/usage.js` reads OpenCode's legacy `message` table,
which OpenCode v2 froze at the migration, so Honey shows no OpenCode sessions
after the upgrade. The same bug is reported upstream in
[Green-PT/honey-for-devs#69](https://github.com/Green-PT/honey-for-devs/issues/69)
and fixed for the published CLI in
[#70](https://github.com/Green-PT/honey-for-devs/pull/70).

The app bundle ships its own copy of `usage.js` (it also records `session_id`,
which the published CLI does not), so the upstream fix does not reach it. This
directory keeps that patch under version control until a Honey release carries
the fix.

## Use

    ./apply.sh              # patch /Applications/HoneyForMac.app
    ./apply.sh /path/to/HoneyForMac.app

The script:

1. refuses if the bundle is not the build the patch targets (dry run first);
2. backs the original up to `~/.local/share/honey-backup/usage.js.orig`;
3. applies `opencode-v2.patch`;
4. ad-hoc signs the bundle, since editing resources invalidates the signature;
5. restarts Honey if it was running;
6. runs the scanner once to check it does not error.

Re-running is a no-op.

## After an update

Sparkle replaces the whole bundle, so the patch is gone. Run `./apply.sh` again.
If it refuses, the app's `bin/usage.js` changed and the patch needs re-porting —
the fix is a single function, `scanOpencode`, about 20 lines.

## What this does not fix

- Savings stays blank for non-Claude agents. That gating lives in
  `bin/honey-report.js` and in the app's stamping code, neither of which is
  published. See the notes in issue #69.
- The bundle is ad-hoc signed after patching. Honey's update check still works,
  but macOS no longer sees GreenPT's notarized signature.

## License

`bin/usage.js` and the patched file are MIT, copyright GreenPT (see `LICENSE`
and `NOTICE` in the repository root).
