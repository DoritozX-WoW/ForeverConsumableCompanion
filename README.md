# Forever Consumable Companion – Spec-Aware

Automatically recommends and tracks consumable buffs based on your active specialization in WoW Forever, with smart stat optimization, inventory tracking, and expiration alerts.

## Switching from healing to melee

A druid can heal one pull in Restoration and switch to Feral for the next. With automatic role selection enabled, FCC reads the new talent allocation as soon as you switch. With suitable items in the same bags, healing power and healer food can give way to a Strength elixir and physical food in Cat Form. Changing to Bear Form can change the food choice again.

- **Stat gains.** FCC compares supported elixirs against the stats already supplied by readable buffs. A mixed-stat elixir can still be useful if one of its bonuses adds value. Hover to inspect the gain.
- **What you can use now.** FCC filters candidates by level and stock. When you use the last of a preferred item, an eligible alternative in your bags can take its place. Enable out-of-stock hints to see what to replenish.
- **When to refresh.** Active buffs dim their icons. A readable timed buff glows in its last 60 seconds by default. If the client restricts buff data, including in PvP, a question mark indicates unknown status or time.

## In game

Install and update FCC through [CurseForge](https://www.curseforge.com/wow/addons/consumable-companion). The same ZIP is available from [GitHub Releases](https://github.com/DoritozX-WoW/ForeverConsumableCompanion/releases). For a manual install, extract the ZIP under `_forever_/Interface/AddOns`, with the TOC directly inside `ForeverConsumableCompanion/`. Open `/fcc` for role overrides, alerts, layout, language and diagnostics. Starting with v0.1.0, ForeverAuras users can copy the separate WA import from `ForeverConsumableCompanion/import.txt` inside the same ZIP.

The upper row shows consumables and the lower row shows main- and off-hand coatings. Hover for stock and the actual left- and right-click bindings. Coatings support assigned-hand, manual-target and advice-only modes. The client handles combat clicks and asks you to confirm replacements.

The minimap potion button opens the same settings as `/fcc` on left-click. Right-click it to lock or unlock both icon rows. The tooltip and chat show the current lock state. Left-drag to save a new position on the map edge, or turn off **Show minimap potion button** in settings. You can always bring the button back with `/fcc`. During combat, settings open once combat ends.

## Recommendation data in v0.2.0

The December 9 CN launch snapshot covers 9 classes, 27 trees and 28 talent/form profiles. It contains 214 item IDs. FCC builds the selection from pinned WoWSims Forever presets, the item and spell database, phase evidence and existing role rules. Shadow Priests receive mana-rune and potion choices alongside damage buffs. Each mage tree has a separate weapon imbue. A tooltip identifies the source of a selection and offers eligible alternatives.

The December raid review adds role-specific survival, mana, melee procs and coating identification. The beta candidate covers 3,051 item mappings and 52 display categories. [Full profile comparison and client checks](docs/nga-raid-review.md)

Preset and rule picks guide everyday use. Alternative means a compatible substitute. Situational depends on the encounter. BiS requires a complete comparable study, and Budget requires price evidence. This release ships no simulation percentages. Swing Timer's December 3 results use a particular build, fight length and baseline; permission to redistribute its consumable results has not been established. For the current phase, 25 items can appear as shopping suggestions, 185 require stock and 4 regional flasks are deferred. Update and reproduce the data with `python scripts/update_consumables.py --latest --report changes.md`. [Sources, review workflow and limitations](docs/consumable-data.md)

## Shared source

For charged consumables such as weapon oils, the icon shows total remaining uses of the recommended item in your bags. Hover for item quantity and uses. If the client withholds charges, the tooltip identifies the item-count fallback. Minimap collectors can discover the bundled DataBroker launcher.

The addon and the WA build consume identical Lua files at the Git commit in `shared.lock`. The canonical catalogue covers 203 candidate items, 82 lists, 9 classes, 27 trees and 28 talent/form profiles at the initial migration. The WA adapter has its own build directory. The original WA repository remains a separately maintained historical project.

**v0.2.0** targets Forever 1.60.1 (interface 16001). Upgrading preserves existing settings and enables the minimap button by default. [Development and release](docs/development.md) · [简体中文](README.zh-CN.md)

Original engine and catalogue maintained by 孙学光影兼修 蓝皮薄肌黄毛@PVP部落 EOF工会. The two-row design was adapted from 王政骁’s clickable consumables tracker.
