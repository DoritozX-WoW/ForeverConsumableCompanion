# Forever consumable data

The current snapshot was reviewed on 2026-12-15 for China's first raid tier. The local game executable reported 1.60.1.71346. FCC targets interface 16001. The announced opening of the first three raids is December 10 in China. A release date alone does not enable a raid item. Review its actual acquisition or zone restriction before changing the phase file. [Chinese announcements](https://wow.blizzard.cn/news/)

## Source audit

| Source | Input | Use |
|---|---|---|
| [WoWSims Forever at the pinned revision](https://github.com/wowsims/forever/tree/b493565a7fd2627997bb742643b360eb11ef4d6d) | December 13 commit. The MIT notice is included in the package LICENSE. | Read the 434 consumable records in `assets/database/db.json`, stat vectors, group keys and item effect IDs. Read generated spell headers in `sim/core/spelldata/spells_auto_gen.go` for durations and triggered food buffs. |
| WoWSims profiles | `ui/specs` contains SIML, JSON player builds and TypeScript preset declarations. `sim/siml/names.json` and `ui/features/settings/model/consumables_auto_gen.ts` resolve upstream symbols to numeric IDs during generation. | Each of 28 role/tree keys names a pinned source in the manifest. Different trees can legitimately share a class preset. A selected entry can represent a build-specific choice. An upstream potion inventory can contain every available potion and is excluded from the selected choices. |
| [Swing Timer results](https://swingtimer.com/wow-forever/consumables/) and [JSON](https://swingtimer.com/data/answers/consumables.json) | Reachable. Web results dated December 13; separate JSON computed December 10, WoWSims 26e8999, level 60, one level-63 target over 120 seconds, four blocks of 1,250 fights. Healer models differ and tank results report threat. | Research reference only. The site's developer page describes reading three rankings files. A redistribution grant for the consumable answers dataset could not be established. The updater does not download the results. The overrides cite a few observed pre-raid item identities; no ranking, measurement, price or log table is included. [Developer documentation](https://swingtimer.com/developers/) · [Terms](https://swingtimer.com/tou/) |
| FCC and phase review | Existing tested class and form handling, verified spell IDs, class restrictions and regional rules. Evidence links are grouped by item ID in the overrides file. | Regional shopping advice is intentionally conservative. Phase evidence includes observations from other Forever realms; CN availability of each trade item has not been independently confirmed. The four nature flasks have CN listings and reviewed per-profile orders. [Matrix, phase audit and independent simulations](nature-flasks.md) |

The December 8 Chinese raid preparation tables document five mutually exclusive crit elixirs. With no covering buffs, caster DPS prefers Night Owl (250337, Intellect). Healers retain their specialization's Intellect or Spirit preference. Melee and tanks prefer Mongoose (13452, Agility), followed by Grizzly (250351, Strength). Hunters prefer Mongoose. The five share the crit effect. Stock, level and effective stat coverage still apply. These are role rules, with no price ranking or measured throughput claim. [NGA reference](https://bbs.nga.cn/read.php?tid=48033028)

The expanded snapshot has 266 distinct IDs, with no phase-blocked entries. 36 have specific phase evidence and 230 have unconfirmed phase evidence. Eligible candidates in either set may appear in the shopping list. Acquisition and verified auction eligibility are separate snapshot fields. 261 have WoWSims catalogue records, including four retained at their last verified revision. Five retain FCC metadata alone. The normalized snapshot distinguishes item-use spells from the persistent aura. It contains 144 identified aura links and 140 spell durations. Actual remaining time and remaining charges always come from the client.

## Alcohol

The December 15 CN tooltip and the pinned Forever data agree on Kreeg's Stout Beatdown (18284, aura 22790, +25 Spirit and −5 Intellect for 900 seconds). [Forever stacking guide](https://www.wowhead.com/forever/guide/consumables-elixirs-stacking-overview-guide) and [WoWSims group tests](https://github.com/wowsims/forever/blob/b493565a7fd2627997bb742643b360eb11ef4d6d/sim/common/shared/consumable_stats_test.go#L187-L221) place it in the same slot as Black Label (21151, aura 25804). Alcohol stacks with Well Fed, elixirs and raid buffs, so Kreeg's must stay out of the elixir Spirit coverage calculation. Other Rum auras occupy the slot without becoming purchase suggestions. [Stomper Kreeg](https://wowfah.com/item/kreegs-stout-beatdown) and [The Gordok Taste Test](https://questing.wiki/wow-forever/quests/5528/) are the acquisition routes.

The five healer profiles and Shadow Priest already have a Spirit recommendation. They prefer Kreeg's in the alcohol slot when both are stocked or both missing. Other profiles prefer Black Label and only consider Kreeg's when carried or active. This is a situational preference with no throughput claim.

[Gordok Green Grog](https://www.x1x.tw/wow/zh-CN/item/18269/) is the fallback drink for all 28 profiles. Its aura 22789 grants 10 Stamina for 900 seconds. The generator verifies the group, aura, stat and duration against the same pinned upstream revision.

## Potions, Healthstones and explosives

The nine caster DPS profiles include [Potion of Elemental Purging](https://goldcap.gg/zh/forever/cn/items/250954) in a separate potion slot and in auction restocking. Item 250954 applies aura 1252558 for 300 seconds. Its 105 spell damage applies only against Elementals, so it contributes no generic spell damage to buff comparisons.

All 28 profiles have one carried-only Healthstone slot beside healing potions. The pinned WoWSims catalogue supplies five ranks with three variants each. The client supplies required levels and cooldowns. The slot offers the highest usable rank first, then another carried option. It never generates a shopping suggestion.

The lower bar has eight groups for 34 carried explosives. The pinned catalogue supplies 33 entries, including the Forever SAF-T and EZ-Thro variants. [Arcane Bomb](https://wowforeverhelper.com/item/16040/arcane-bomb) is a carried-only FCC entry. Client data alone does not establish regional availability. The item tooltip supplies profession and targeting requirements. No explosive generates a shopping reminder. Sapper charges have a dedicated slot and a self-damage warning.

## How the recommendation is chosen

A profile combines upstream selections, compatible stat groups and FCC's level, weapon, class, inventory and existing-buff checks. Within a compatible single-stat elixir group the generator can discover alternatives and order comparable effects by amount. Explicit role overrides keep their previous profile. One-time market price observations are insufficient for a Budget rating. Dark and Demonic Runes have their own emergency row alongside mana potions. Defensive stoneshield potions use the optional combat row. Temporary coatings and weapon imbues use separate slots on each weapon. A previously active alternate buff remains valid when its item is no longer in the bags.

| Tooltip rating | Meaning |
|---|---|
| Preset / role rule | Selected in the mapped Forever build or preferred by a documented FCC rule. |
| Alternative | A compatible fallback after level, stock, phase and benefit checks. |
| Situational | Depends on the encounter, incoming damage or resource demand. |
| BiS | Reserved for a complete reviewed comparison in a single phase, build and encounter. |
| Budget | Requires dated market evidence, a region and a comparator. |

There are no redistributed simulation percentages or Budget ratings in this release. For a future licensed study, scope one record to one profile and one row. Supply metric, level, phase, build, baseline, encounter, duration, targets, engine, license and source. Only measured candidates are reordered within the measured positions. Healers use HPS and tanks require survival measurements. Source-stat changes and estimates from partial buff coverage remain separate from simulated gain.

## Regenerate and review

With Python 3 and `lupa==2.8`, run:

```sh
python scripts/update_consumables.py --verify
python scripts/update_consumables.py --latest --report changes.md
python scripts/update_consumables.py --check
python -m unittest discover -s tests -p 'test_consumables.py'
```

The default fetch uses an immutable commit. For a local Git checkout use `--upstream PATH`. Generation reads Git blobs and does not execute upstream source. Inputs, normalization and validation finish before output is replaced. A failed download preserves the working dataset. The snapshot records the source revision, commit date, phase review and reproducible snapshot date. Unrelated upstream commits produce no update.

Review `data/consumables_sources.json`, `data/consumables_overrides.json`, `data/consumables.json` and the generated Lua. Commit the generated core first and point `shared.lock` at that commit in a second commit. Preserve its ancestry when merging the review branch. Both hosts consume that pin. Neither host performs network access.

The Tuesday workflow also accepts a manual dispatch. It submits changed data on a review branch, runs the native and WA regressions, and attaches a difference report. Organization policy currently prevents the workflow token from creating a pull request. In that case the job supplies the compare link for a maintainer. Changes never create a release tag automatically.

## In-game acceptance

On 2026-12-08 the project owner reported successful testing of v0.2.0-beta.1 on the Chinese Forever client and approved promotion to v0.2.0. The report covers overall acceptance. The following scenarios remain the regression checklist for future changes.

Compare the addon and WA on a level-60 CN client across talent changes. Check Arcane, Fire and Frost weapon imbues alongside an oil, both weapon hands, the Shadow Priest's rune and mana potion, an alternate food buff, and a restricted battleground aura. Check that the missing-stock indicator, actual secure bindings and localized native item information agree. Repeat with an existing manual role override and settings.

[December raid catalogue and eligibility review](nga-raid-review.md)
