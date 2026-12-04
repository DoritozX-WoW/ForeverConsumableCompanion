# Development and releases

## Shared source

`Shared/Database.lua` holds the canonical catalogue. `Shared/Engine.lua` resolves profiles, inventory, stat coverage, exclusivity and gains. Weapon coatings use Forever's native API in `Shared/WeaponEnchants.lua`. Both hosts use the item buttons and tooltips in `Shared/Actions.lua`. The original migration revision is recorded in `Shared/migration-revision`.

Commit shared changes first, then set `shared.lock` to that commit's full SHA. Both builds check the working files against the pinned Git blobs. The addon adapter reads SavedVariables and renders native frames and cooldowns. The WA adapter reads root settings and translates engine output to trigger states. Its independent group names, UIDs and layout live in `wa/layout.json`. The original WA repository and Wago configuration are maintained separately.

## Local verification

Run from the repository root with Lua 5.1, luacheck and Python with `lupa==2.8`. The reference host's Libs directory contains LibSerialize and LibDeflate, with Transmission.lua one directory above.

```sh
python scripts/shared.py
lua5.1 tests/addon.lua
python tests/parity.py
python -m unittest discover -s tests -p 'test_release.py'
python wa/build.py --libs /path/to/ForeverAuras/Libs
luacheck Core.lua UI.lua Settings.lua Shared
/path/to/packager/release.sh -t "$PWD" -d -g forever
python scripts/verify_zip.py .release/*.zip
```

The WA build validates a decode round trip for all nodes and writes `wa/dist/import.txt`. CI pins the reference 1.4.22 codec archive by SHA-256. The host comparison runs 28 class, talent and form combinations with four inventory, buff, zone and restriction scenarios. It checks recommended and alternate items, shopping suggestions, priority, gains, exclusivity, visibility and bindings across all 44 rows.

## Project listing

Use the English and Simplified Chinese copy in [CurseForge project listing](curseforge-listing.md) for project 1848049. The public display name is **Forever Consumable Companion – Spec-Aware**. Package paths, the repository slug and the SavedVariables name are upgrade identifiers.

## Release procedure

1. Push the release commit to main. Wait for its full build, tests and ZIP verification to succeed.
2. Tag that exact commit and push the tag. The build runs the pinned BigWigs packager v2.7.0 in standalone mode on both refs. Its Actions integration suppresses branch packages when the commit is tagged. Standalone mode always generates the ZIP for inspection.
3. The tag job publishes the tested ZIP and WA import through a GitHub draft. Alpha and beta tags keep the GitHub pre-release flag. The CurseForge destination is project 1848049, game version 1.60.1, Forever version type 88568. The uploader reads its token from the repository secret.
4. Publication is serialized by tag. A unique intent asset records the version, channel and hashes before the single upload request. An existing receipt verifies the GitHub asset hashes and allows a retry to finish the draft. If only an intent exists, inspect the original job log and the author's file list. When a matching file exists, reconcile its ID, type and bytes and attach the verified receipt before rerunning. An ambiguous response requires investigation before any further submission.
5. Check the file's moderation status separately. Compare the downloaded CurseForge bytes with the GitHub asset. Record project discoverability and desktop search, installation and update detection independently.

## Client acceptance

The project owner tested v0.1.0-alpha.2 on the Chinese WoW Forever client (interface 16001) and confirmed that text appears in settings and consumable icon labels no longer overlap. This acceptance supports promotion to v0.1.0-beta.1. The addon keeps the same SavedVariables name and schema.

The reference executable and FrameXML were 1.60.1.71139. The Shadow Power clock regression uses native duration objects with GetTime. Restricted data produces an unknown state. Weapon coating times are reported in milliseconds per hand. Dual talents, forms, combat clicks, manual coating replacement and raid taint remain distinct in-game scenarios.
