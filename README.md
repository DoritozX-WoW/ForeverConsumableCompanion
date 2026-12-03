# Forever Consumable Companion

A native World of Warcraft Forever addon for personal raid consumables. Install the ZIP from Releases under `_forever_/Interface/AddOns` and open `/fcc` in game. The TOC belongs directly inside `ForeverConsumableCompanion/`. The separate `import.txt` asset is for players who prefer ForeverAuras.

FCC selects items by class, talent points, form, level, bags, zone, weapon and current buffs. The upper row holds consumables and the lower row holds weapon coatings. Hover an icon to inspect its active buff, stock, gains and bound actions. Left and right click use the displayed choices. Coatings support assigned-hand, manual-target and advice-only modes. The client handles combat clicks and replacement confirmation.

Active buffs dim. Zero stock appears in grey. A question mark identifies unavailable buff information. A readable buff glows in its final 60 seconds by default. Unlock the group in settings to drag its handle. The same panel controls scale, language, role overrides, optional items, performance counters and diagnostics.

## Shared source

The addon and the WA build consume identical Lua files at the Git commit in `shared.lock`. The canonical catalogue covers 203 candidate items, 82 lists, 9 classes, 27 trees and 28 talent/form profiles at the initial migration. The WA adapter has its own build directory. The original WA repository remains a separately maintained historical project.

Beta **v0.1.0-beta.1** targets Forever 1.60.1 (interface 16001). In-game testing on the Chinese client confirmed that settings text is visible and consumable icon labels no longer overlap. Upgrading from alpha.2 preserves existing settings. [Development and release](docs/development.md) · [简体中文](README.zh-CN.md)

Original engine and catalogue maintained by 孙学光影兼修 蓝皮薄肌黄毛@PVP部落 EOF工会. The two-row design was adapted from 王政骁’s clickable consumables tracker.
