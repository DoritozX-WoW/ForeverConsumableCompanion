# CN raid consumable review · v0.2.1-beta.1 candidate

The December 8 NGA archive contains thirteen role/class tables. Each was read alongside the December 8 WoWSims revision and the v0.2.0 catalogue. Counts below use one mapping per (tree/form, display row, item ID). Multiple hands or roles can count the same item. Historical WA development remains in ForeverConsumables; distributable FCC addon and WA builds consume only the Git blobs in FCC's shared.lock. Existing WA names, UIDs and saved settings remain upgrade identifiers.

| Scope | v0.2.0 | Candidate |
|---|---:|---:|
| Unique items (including four blocked) | 210 | 214 |
| Profile-row-item mappings | 2,537 | 3,051 |
| Populated profile rows | 605 | 757 |
| Runtime categories | 48 | 52 |
| Class / tree / form profiles | 9 / 27 / 28 | 9 / 27 / 28 |

## Four new catalogue records

| Item | Use and persistent identity | Eligibility and acquisition | Profiles |
|---|---|---|---|
| [Elixir of Minor Force 247755](https://foreverdb.net/item/247755-elixir-of-minor-force) | 1245249 applies +1 physical damage for 30 min. Separate from AP and crit. | Alchemy product. WoWSims catalogue level 5; actual required level comes from the item API. | Melee and tanks, including both feral forms. The hunter sheet lists it, but the ranged damage application is unconfirmed. |
| [Black Label Rum 21151](https://foreverdb.net/item/21151-rumsey-rum-black-label) | 25804 grants +15 stamina for 15 min. The Rum group conflicts with Kreeg's 22790 and is distinct from Well Fed. | Fishing loot in Forever; catalogue level 1. | All 28. |
| [Dragonbreath Chili 12217](https://foreverdb.net/item/12217-dragonbreath-chili) | 15852 is the ten-minute melee proc aura; 15851 deals damage. Independent of Well Fed. | Cooking product; requires level 25. | Melee DPS, protection paladin and optionally shadow priest in melee. |
| [Shadow Oil 3824](https://foreverdb.net/item/3824-shadow-oil) | Application 3594 installs temporary enchant 25 for 30 min. The proc spell is 350026. Use the client enchant clock. | Alchemy product; requires level 24 and an eligible melee weapon. | Retribution and protection paladin main hand. Replaces a temporary oil or stone on that hand; separate from the class imbue slot. |

No consumption profession or class requirement is recorded for these four items. Craft skill and use requirements are distinct. These acquisition methods are from Forever client data or observations. CN server drops, vendors and prices were not independently observed. All four use possession-only suggestions. The tables inform eligibility; no simulation percentages, market comparisons or BiS claims were imported.

## Source-to-profile decisions

- Tanks (sheet 16) gain AP where absent. Juju Might applies to both AP types; firewater only to melee. Protection paladin gets Shadow Oil and chili. Warrior and bear tanks retain stones and mitigation.
- Healers (17) gain optional survival and the complementary intellect/spirit Blasted Lands reward. Their healing power, mana, food and emergency policies stay separate from DPS.
- Shadow priest (18) gains optional melee chili. Warlocks (19) have both major class stones; mages (20) keep their three tree-specific preferred staff scrolls with alternatives. Balance (21) and elemental (22) retain nature damage. All gain possession-based survival suggestions.
- Cat (23) gains the mana flask, mana regeneration for shifting, and chili. Rogues (24) retain poison plus a separate temporary layer. Enhancement (25) gains both elemental stone hands and additional flask choices.
- Hunters (26) gain mana oils on equipped melee weapons and the mana flask. The physical damage elixir remains pending ranged verification. Firewater neither grants nor covers ranged AP.
- Retribution (27) gains Shadow Oil and a spell-food option. DPS warriors (28) gain Minor Force and optional survival. Guide-only spell power / fire power for chili is considered only with chili in stock or active on the relevant profiles.
- Survival stock and renewal are tracked without DPS shopping alerts. Phalanx shares a health group with Greater Fortitude; its armor and health are evaluated separately. The four regional flasks remain blocked pending acquisition evidence. The CN raid opening was announced for December 10 at 07:00 Beijing time. [CN announcement](https://wow.blizzard.cn/news/24303009/)
- Burst and emergency potions retain their existing opt-ins. Healthstones, explosives, encounter-specific protection/movement potions, quest recovery items and secondary profession consumables are outside default shopping. No new simultaneous-use or cooldown promises are made for these. The guide's suggested use order for chili plus food, ranged physical damage, in-game item/imbue timers, combat taint and CN acquisition still need client verification.
- The provided patch targeted 23b315f. It substituted hand-written item records for upstream types, did not distinguish actual oil enchant IDs, omitted manual plan membership, and used a potion template without long-buff warning conditions. These changes were implemented against the current shared data and host adapters instead.

[NGA archive source](https://bbs.nga.cn/read.php?tid=48033028) · [Pinned Forever database and simulator tests](https://github.com/wowsims/forever/tree/9d41fb062cec6ed1998a20ab24d83f02e7c7772e) · [Complete per-row changes](nga-raid-delta.md)

## Per-profile mapping counts

| Tree / form | Before | After | Added records by item ID |
|---|---:|---:|---|
| 11326/caster | 70 | 86 | 21151 |
| 11328/caster | 69 | 85 | 21151 |
| 11340/healer | 85 | 101 | 21151 |
| 11347/melee | 93 | 122 | 12217, 21151, 247755 |
| 11347/tank | 104 | 109 | 21151, 247755 |
| 11362/healer | 83 | 100 | 21151 |
| 11363/melee | 117 | 139 | 12217, 21151, 247755 |
| 11370/ranged | 86 | 109 | 21151 |
| 11371/ranged | 86 | 109 | 21151 |
| 11372/ranged | 86 | 109 | 21151 |
| 11486/healer | 84 | 101 | 21151 |
| 11541/tankcaster | 151 | 158 | 3824, 12217, 21151, 247755 |
| 11559/melee | 128 | 148 | 3824, 12217, 21151, 247755 |
| 11572/melee | 107 | 131 | 12217, 21151, 247755 |
| 11573/melee | 107 | 131 | 12217, 21151, 247755 |
| 11580/melee | 107 | 131 | 12217, 21151, 247755 |
| 11582/caster | 77 | 95 | 21151 |
| 11594/caster | 78 | 96 | 21151 |
| 11601/caster | 78 | 96 | 21151 |
| 11608/healer | 86 | 102 | 21151 |
| 11615/healer | 86 | 102 | 21151 |
| 11622/caster | 75 | 93 | 12217, 21151 |
| 11629/caster | 70 | 87 | 21151 |
| 11636/caster | 71 | 88 | 21151 |
| 11637/caster | 71 | 88 | 21151 |
| 11650/melee | 86 | 110 | 12217, 21151, 247755 |
| 11657/melee | 86 | 110 | 12217, 21151, 247755 |
| 11670/tank | 110 | 115 | 21151, 247755 |
