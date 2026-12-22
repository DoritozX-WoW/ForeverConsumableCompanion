# Development and releases

## Shared source

The reviewed WoWSims snapshot in `data/consumables.json` generates `Shared/GeneratedConsumables.lua`; `Shared/Database.lua` supplies FCC's base rules and catalogue mappings. See the [source and phase review](consumable-data.md). `Shared/Engine.lua` resolves profiles, inventory, stat coverage, exclusivity and gains. Weapon coatings use Forever's native API in `Shared/WeaponEnchants.lua`. Both hosts use the item buttons and tooltips in `Shared/Actions.lua`. The original migration revision is recorded in `Shared/migration-revision`.

Commit shared changes first, then set `shared.lock` to that commit's full SHA. Both builds check the working files against the pinned Git blobs. The addon adapter reads SavedVariables and renders native frames and cooldowns. The WA adapter reads root settings and translates engine output to trigger states. Its independent group names, UIDs and layout live in `wa/layout.json`. The original WA repository and Wago configuration are maintained separately.

## Review candidate v0.2.1-beta.2

The host adapters send saved options to one shared evaluator. `ns.displayClass` uses the profile, the row purpose and the candidate tier. Apply category eligibility before both inventory selection and the two coverage passes. Actual aura coverage comes from the event-driven aura scan even if the row is hidden. Keep phase and acquisition evidence in the generator inputs; the Infinite Atlas item and recipe input hashes are recorded in the overrides.

ForeverAuras 1.4.22 builds a selected group's native options via `TraverseLeafsOrAura`. The builder projects the three controls onto one always-loaded existing icon (row 1). Its load callback passes `aura_env.config` to the instance, and schedules a shared refresh. Existing root config values still supply the other options. Two noninteractive legacy keys keep the host validator from discarding the old booleans. The leaf persists its migration state in `aura_env.saved`. No periodic worker or host modification is required.

Run `python tests/shopping.py` for the 28-profile shopping matrix, or add `--atlas /path/to/items.json` to regenerate the named list. After extracting the reference codec archive, run `python tests/wa_upgrade.py /path/to/extracted/archive`. It runs the host's config validator and native option setter against simulated clients. For the untagged PR build, CI sets the candidate TOC and filename from the changelog. See [review and acceptance](shopping-review.md).

## Local verification

Run from the repository root with Lua 5.1, luacheck and Python with `lupa==2.8`. The reference host's Libs directory contains LibSerialize and LibDeflate, with Transmission.lua one directory above.

```sh
python scripts/shared.py
python scripts/update_consumables.py --check
lua5.1 tests/addon.lua
lua5.1 tests/minimap.lua
python tests/parity.py
python -m unittest discover -s tests -p 'test_*.py'
python wa/build.py --libs /path/to/ForeverAuras/Libs
luacheck *.lua Shared
/path/to/packager/release.sh -t "$PWD" -d -g forever
cp wa/dist/import.txt .release/ForeverConsumableCompanion/import.txt
(cd .release && zip -X *.zip ForeverConsumableCompanion/import.txt)
python scripts/verify_zip.py .release/*.zip --wa wa/dist/import.txt
```

The WA build validates a decode round trip for all nodes and writes `wa/dist/import.txt`. CI pins the reference 1.4.22 codec archive by SHA-256. The host comparison runs 28 class, talent and form combinations with four inventory, buff, zone and restriction scenarios. It checks recommended and alternate items, shopping suggestions, priority, gains, exclusivity, visibility and bindings across all 60 rows.

## Project listing

Use the English and Simplified Chinese copy in [CurseForge project listing](curseforge-listing.md) for project 1848049. The public display name is **Forever Consumable Companion – Spec-Aware**. Package paths, the repository slug and the SavedVariables name are upgrade identifiers.

Direct players to CurseForge or GitHub Releases for downloads. Set the CurseForge Source URL to https://github.com/DoritozX-WoW/ForeverConsumableCompanion and the Issues URL to https://github.com/DoritozX-WoW/ForeverConsumableCompanion/issues. The public GitHub release retains the ZIP, the standalone WA import and the upload receipt. Starting with v0.1.0, the ZIP contains the same import as a text file outside the TOC.

The distributed LICENSE credits the original engine and catalogue maintainer and the author of the clickable layout. The recorded upstream migration revision carries those credits in its README and has no standalone license file. The packager and the reference host's codecs are build tools; the distribution contains the generated import and FCC runtime files. Keep these notices with future packages and review the terms of any new bundled code.

## Release procedure

1. Push the release commit to main. Wait for its full build, tests and ZIP verification to succeed.
   For v0.1.0, install the addon ZIP from that main build and obtain the owner's in-game acceptance before creating the tag.
2. Tag that exact commit and push the tag. The build runs the pinned BigWigs packager v2.7.0 in standalone mode on both refs. Its Actions integration suppresses branch packages when the commit is tagged. Standalone mode always generates the ZIP for inspection.
3. The tag job publishes the tested ZIP and WA import through a GitHub draft. Alpha and beta tags keep the GitHub pre-release flag. The CurseForge destination is project 1848049, game version 1.60.1, Forever version type 88568. The uploader reads its token from the repository secret.
4. Publication is serialized by tag. A unique intent asset records the version, channel and hashes before the single upload request. An existing receipt verifies the GitHub asset hashes and allows a retry to finish the draft. If only an intent exists, inspect the original job log and the author's file list. When a matching file exists, reconcile its ID, type and bytes and attach the verified receipt before rerunning. An ambiguous response requires investigation before any further submission.
5. Check the file's moderation status separately. Compare the downloaded CurseForge bytes with the GitHub asset. Record project discoverability and desktop search, installation and update detection independently.

## Client acceptance

### Native item tooltip acceptance

On 2026-12-05 the project owner accepted the installed standalone addon candidate from commit `36a191a` on the Chinese Forever client for release as v0.1.1. The WA import passed automated verification.

Use the same character to test the addon and WA separately on Forever 1.60.1 (interface 16001).

- Hover a row with two different items. Compare each section against the client's item-link tooltip for name color, effects, stats, duration and restrictions. Check the actual left and right bindings and the physical quantity or remaining charges.
- Enable missing-item suggestions and empty one category. Check the item name at the top, the red zero-stock line, gain and any known acquisition hint. An empty slot must have no usable item binding.
- With a cold item cache, keep the pointer still until details arrive. Move to another icon or another addon's tooltip during loading and check that the previous item never replaces the new tooltip.
- Check both FCC languages, a battleground with restricted aura data, and a tooltip that is already open when inventory changes. Native descriptions follow the client language. Check for duplicate lines, flashing and Lua errors.

### v0.1.0 minimap checklist

Use the addon ZIP inside the successful main run's distribution artifact. The branch build uses a Git-derived TOC version. Record the tested commit, client build, locale and any Lua or blocked-action messages.

- Upgrade with existing settings. Check that role, scale, icon group location and lock are preserved and that the potion is visible by default.
- Left-click the potion and compare the category with `/fcc`. Hover and verify the product name, state and all three controls in both English and Simplified Chinese.
- Keep settings open. Right-click twice and check the checkbox, drag handle, tooltip and one chat message per click. Change the checkbox directly and check the tooltip and handle again.
- Enable MBB, MBB Reborn and HidingBar individually. Check automatic discovery after login, left/right clicks inside each collector and retained placement after combat. Check the saved angle and visibility with the collector disabled. The bundled libraries are the four Lua files from LibDBIcon v12.1.2 (CurseForge file 9278071).
- With two bottles of Wizard Oil (20750) holding three and five uses, run `/dump C_Item.GetItemCount(20750), C_Item.GetItemCount(20750,false,true)`. Verify 2 and 8, then 2 and 7 after applying one charge. Compare the addon and WA on the same character. Check an ordinary potion and exclude banked bottles.
- Put three bottles of the same oil with five, two and three uses in different bag slots. Check individual bag tooltips after each click. Expect 5/1/3, then 5/empty/3, then 5/empty/2 when charges are readable. Move the selected bottle between uses and try the other hand. Check that cancelling replacement consumes nothing and that the alternate oil uses its own bottle.
- Drag the potion to different sides of the minimap at your usual UI scale. Releasing it must leave settings closed. Reload the UI and check its position. Hide it, reload, then restore it with `/fcc`; the position should be preserved.
- In a battleground, repeat the clicks during combat. The selected lock updates immediately, any protected layout waits, and repeated settings requests open the panel once after combat. Check BugGrabber and blocked-action messages. Confirm combat item bindings still behave as before.

The project owner tested v0.1.0-alpha.2 on the Chinese WoW Forever client (interface 16001) and confirmed that text appears in settings and consumable icon labels no longer overlap. This acceptance supports promotion to v0.1.0-beta.1. The addon keeps the same SavedVariables name and schema.

The reference executable and FrameXML were 1.60.1.71139. The Shadow Power clock regression uses native duration objects with GetTime. Restricted data produces an unknown state. Weapon coating times are reported in milliseconds per hand. Dual talents, forms, combat clicks, manual coating replacement and raid taint remain distinct in-game scenarios.
