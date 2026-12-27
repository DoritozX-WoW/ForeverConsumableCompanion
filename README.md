# Forever Consumable Companion – Spec-Aware

## Quick start

FCC automatically detects your talents and form in WoW Forever. It tracks 266 consumables across 28 specializations and forms, including Nature Flasks, food, elixirs and weapon enchants. Available in English and Simplified Chinese.

- **Set up**  Type `/fcc` or left-click the minimap potion. Unlock the panel, drag the left side of the top row and click Lock. Use `/fcc show` to bring it back.
- **Use and restock**  Hover for effects, stock, alternatives and click bindings. Enable Show out-of-stock items for shopping suggestions.
- **Auction House (addon only)**  Click FCC Restock at the top left of the Auction House. Drag to move the button or right-click to reset it. The list follows your current spec. Click the role button to cycle filters or right-click to go back. Reopening the list restores Auto.
- **Quantities**  Lower ranks are hidden. The selected spec’s preferred flask appears first for manual entry, followed by items in your bags. Each new list starts at zero. Top up to one stack fills the shortfall for carried, unhidden items. It skips flasks and makes no price checks or purchases.
- **Per-purchase limit**  The default is 50 gold for the full quantity of one item. Enter a gold amount on the right and press Enter or Apply to save. Zero pauses buying. If a total exceeds the limit, raising the limit requires a new quote.
- **Prices and payment**  Get quotes shows each estimated total. Click Buy to check the live price and pay if the total stays the same or falls. Higher prices require a separate click on Accept price. Skip the item or Cancel remaining orders at any time before purchase.
- **Sort/Hide**  Drag icons to swap. Right-click to hide or restore an item. A red X marks hidden icons. Click Done to exit.
- **Layout**  Click Fit to choose columns automatically. Adjust rows, scale, spacing, categories, effect labels and the menu in settings.
- **Buffs**  Enable Hide active buff icons to remove active effects. Optionally bring them back in the last five minutes.
- **Combat and raids**  Enable the lower combat bar for manual potion, rune and explosive clicks. Set combat visibility per bar. Enable Hide outside raids to hide both bars while solo or in a party.

<details>
<summary>Settings and recommendation details</summary>

## Switching from healing to melee

A druid can heal one pull in Restoration and switch to Feral for the next. With automatic role selection enabled, FCC reads the new talent allocation as soon as you switch. With suitable items in the same bags, healing power and healer food can give way to a Strength elixir and physical food in Cat Form. Changing to Bear Form can change the food choice again.

- **Stat gains.** FCC compares supported elixirs against the stats already supplied by readable buffs. A mixed-stat elixir can still be useful if one of its bonuses adds value. Hover to inspect the gain.
- **What you can use now.** FCC filters candidates by level and stock. When you use the last of a preferred item, an eligible alternative in your bags can take its place. Enable out-of-stock hints to see what to replenish.
- **When to refresh.** Active buffs dim their icons. A readable timed buff glows in its last 60 seconds by default. If the client restricts buff data, including in PvP, a question mark indicates unknown status or time.

To see only effects that still need attention, enable **Hide active buff icons** in `/fcc` or in the FCC root group's **Custom Options** in ForeverAuras. This setting is off by default. Active food buffs, elixirs, flasks and weapon coatings disappear from the grid along with their countdowns and warning glows. The remaining icons close the gaps. When an effect ends, its icon returns if it still qualifies.

With hiding enabled, select **Show icons again with 5 minutes or less remaining** to bring icons back at 5:00. Refreshing the buff hides its icon again if more than five minutes remain. This option defaults to off and leaves the warning glow timing unchanged. Active effects with unreadable times stay hidden.

**Weapon oils** automatically use one bottle at a time across both hands. FCC starts with the fewest charges when it can read them. The icon still shows total uses across all bottles.

Melee and tank profiles include **Elemental Sharpening Stone** for each eligible hand. If it is the only coating in your bags, its own icon appears. If another coating takes priority, an available right-click slot offers the stone. When both clicks are assigned, hover to check stock. Enable out-of-stock hints to see it as a shopping option.

## Developer preview

Open `/fcc test` out of combat. Choose a class and specialization, inventory, buff timing, weapon setup and separate enchants for each hand. FCC runs its regular recommendations against a level-60 sample character. Every simulated item button is unbound. The panel title shows the simulated character. Choose **Exit preview** or use `/fcc test off` to refresh your real character. Reloading also ends the session. With the WA alone, open **Settings → AddOns → FCC · Developer Preview**. When both updated hosts are loaded, one panel controls both.

## In game

Install and update FCC through [CurseForge](https://www.curseforge.com/wow/addons/consumable-companion). The same ZIP is available from [GitHub Releases](https://github.com/DoritozX-WoW/ForeverConsumableCompanion/releases). For a manual install, extract the ZIP under `_forever_/Interface/AddOns`, with the TOC directly inside `ForeverConsumableCompanion/`. Open `/fcc` for role overrides, alerts, layout, language and diagnostics. Starting with v0.1.0, ForeverAuras users can copy the separate WA import from `ForeverConsumableCompanion/import.txt` inside the same ZIP.

The panel opens with eight icons per row. Choose **Fixed columns** to wrap at the selected width, or **Fixed rows** to balance icons across up to the selected number of rows (1–30 per group). Settings display the active slider and remember both values. Rows center independently. Weapon coatings occupy a separate grid below by default; turn off **Separate weapon grid** to combine them. Hover for stock and the actual left- and right-click bindings. Coatings support assigned-hand, manual-target and advice-only modes. The client asks you to confirm replacements.

Enable **Hide outside raids** in `/fcc` or the aura’s Custom Options to hide both bars while solo or in a normal party. This starts off and checks raid group membership, regardless of location. Joining a raid respects manual visibility and each bar’s combat setting. Sorting and preview still work solo. If you enter a raid mid-fight without pre-bound combat shortcuts, the addon prepares them after combat.

Out of combat, choose **Fit** in the menu or **Fit columns** beside Grid layout in `/fcc`. The addon selects the fixed column count that uses the least screen area for the current visible icons, sections, labels and header. Hidden items and editing placeholders are excluded. The choice persists without changing icon order, scale, spacing or the saved row limit. Click again to recalculate after changing profiles or visibility.

The standalone addon starts unlocked. Drag the left side of the top row to move the panel. At either screen edge the menu and sorting instructions move inward so the icons can sit flush against the edge. **Fold** keeps the menu on screen. **Hide** hides the whole panel. Use `/fcc show` to restore it. The quick menu and the short effect labels above the icons are enabled by default and can be switched off separately in `/fcc`. With the menu off, the drag handle remains available when unlocked. Hover an icon for its complete effects.

In the addon editor, **drag to swap and right-click to hide or restore**. A red X marks hidden items until you select Done. Gaps close automatically. Visibility follows the item (and weapon hand for coatings), so other items sharing its slot can still appear. Manual hiding takes priority over the last-five-minute reminder. **Unhide all** clears manual hides without changing your order or automatic filters.

Select **Sort/Hide** in the menu or enable reordering in `/fcc`. Weapon coatings join the main grid. Drag one icon onto another to swap their positions, then click **Done**. The order is saved by monitoring slot, so changing item ranks or stock does not reset it. Combat shortcuts can swap with other combat shortcuts. Combat ends editing. **Reset icon order** restores the original sequence. Enable the separate weapon grid again if desired.

Enable **Show the lower combat bar** in `/fcc` to place potions, Healthstones, runes, burst items and carried explosives below the other icons. Both sections move together and share scale, spacing and grid limits. The addon binds left and right clicks before combat. Click manually and select a target if prompted. Empty stacks show zero until FCC can change the binding after combat. Profession requirements and cooldowns still apply. Sapper charges also damage you.

Caster DPS can use **Potion of Elemental Purging** next to mana potions. It increases spell damage against Elementals by 105 for 5 minutes. You can also find it in the auction house restock list.

Both combat hide switches default to off. To keep only the shortcuts in combat, enable the lower bar and select **Hide the main consumable rows in combat**. Manual panel changes apply to protected slots after combat. The standalone aura provides the same layout and visibility controls under **Custom Options** and is display-only during combat.

The minimap potion button opens the same settings as `/fcc` on left-click. Shift-left-click toggles the panel. Right-click locks or unlocks its position. The tooltip and chat show the current lock state. Left-drag to save a new position on the map edge, or turn off **Show minimap potion button** in settings. You can always bring the button back with `/fcc`. During combat, settings open once combat ends.

Use `/fcc toggle`, `/fcc show` or `/fcc hide` even when the minimap icon is hidden. Panel visibility persists between sessions. In the standalone WA select the FCC root in ForeverAuras and open **Custom Options** to restore **Show consumable panel**, choose the grid mode or change spacing. Each edition saves its own display preferences. Protected layout changes take effect after combat.


## Shopping with empty bags

Open `/fcc` or select the FCC root in ForeverAuras → Custom Options. **Defensive & Survival Consumables** and **Special Buff Consumables** start enabled. **Show the lower combat bar** starts disabled. Healthstones and explosives appear only when carried. Healthstones have their own slot next to healing potions. Left-click uses the highest usable rank, and right-click uses the next available choice. A tank’s core mitigation and a specialization’s core quest items stay eligible when you turn off optional categories. With out-of-stock suggestions enabled, hover a row for its preferred item, substitutes, stock, charges, source and supported stat gains. Each eligible row shows one choice per purpose or weapon hand.

On upgrade, FCC retains the old burst and emergency selections individually until you change the combined checkbox. A WA update that keeps user settings can inherit an enabled legacy subset while the newly added native checkbox still appears unchecked. Checking it explicitly selects both kinds; unchecking it then hides both. Keep existing positions and custom settings in the import dialog.

[Default shopping lists for all 28 profiles](docs/shopping-profiles.md) · [Shadow Priest comparison and test scope](docs/shopping-review.md)

## Recommendation data

The current CN raid snapshot covers 9 classes, 27 trees and 28 talent/form profiles. It contains 266 item IDs. FCC builds the selection from pinned WoWSims Forever presets, the item and spell database, phase evidence and existing role rules. Shadow Priests receive mana-rune and potion choices alongside damage buffs. Each mage tree has a separate weapon imbue. A tooltip identifies the source of a selection and offers eligible alternatives.

**Defensive & Survival Consumables** controls the alcohol slot. Kreeg's Stout Beatdown (+25 Spirit, −5 Intellect) and Rumsey Rum Black Label (+15 Stamina) share a slot with the fallback Gordok Green Grog (+10 Stamina). All last 15 minutes and stack with food and elixirs. When both preferred drinks are in your bags, left-click uses Kreeg's for healers and Shadow Priests or Black Label for other profiles. Right-click uses the other drink. While a drink is active, only the matching refresh is available. Its timer remains visible after the last bottle.

The current version covers 4,129 item mappings and 60 display categories. [Full profile comparison and client checks](docs/nga-raid-review.md)

Preset and rule picks guide everyday use. Alternative means a compatible substitute. Situational depends on the encounter. BiS requires a complete comparable study, and Budget requires price evidence. This release ships no simulation percentages. Swing Timer's December 13 web results use a particular build, fight length and baseline; permission to redistribute its consumable results has not been established. The four nature flasks share one slot with ordinary flasks. Hunters can shop for Natural Aggression in town; Shadow defaults to Supreme Power. [28-profile matrix and reproducible simulations](docs/nature-flasks.md) Eligible out-of-stock items can carry a quest, crafting, drop or unconfirmed-source hint. Update and reproduce the data with `python scripts/update_consumables.py --latest --report changes.md`. [Sources, review workflow and limitations](docs/consumable-data.md)

</details>

## Shared source

For charged consumables such as weapon oils, the icon shows total remaining uses of the recommended item in your bags. Hover for item quantity and uses. If the client withholds charges, the tooltip identifies the item-count fallback. Minimap collectors can discover the bundled DataBroker launcher.

The addon and the WA build consume identical Lua files at the Git commit in `shared.lock`. The canonical catalogue covers 203 candidate items, 82 lists, 9 classes, 27 trees and 28 talent/form profiles at the initial migration. The WA adapter has its own build directory. The original WA repository remains a separately maintained historical project.

**v0.3.1** starts the standalone addon unlocked on fresh installs and labels the drag handle above the icons. Upgrades preserve your saved position and lock setting. FCC targets Forever 1.60.1 (interface 16001). [Development and release](docs/development.md) · [简体中文](README.zh-CN.md)

Original engine and catalogue maintained by 孙学光影兼修 蓝皮薄肌黄毛@PVP部落 EoF 公会. The two-row design was adapted from 王政骁’s clickable consumables tracker.
