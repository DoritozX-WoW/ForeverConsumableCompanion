# v0.2.3-beta.3 (review candidate)

- Review all 28 flask profiles against the December 13 CN market and WoWSims snapshot. Merge ordinary and regional choices into one flask row. Show raid shopping in town, conditional hit estimates and zone-specific benefits.
- Keep active flask timers when stock is empty or the player changes zones. Retain developer preview, weapon deduplication and WA identities.
- The current spell record for Minor Elixir of Force (247755) lasts 60 minutes.

# v0.2.3-beta.2 (review candidate)

- Add a session-only, click-disabled developer preview for all 28 profiles. Inspect sample inventory, buffs, equipment and enchants with the production engine. Open it with `/fcc test` or the WA settings entry.
- 新增仅本次登录有效的开发者测试面板，可切换全部 28 种专精与形态，并模拟背包、增益和主副手附魔。测试期间禁用物品使用。

# v0.2.3-beta.1 (review candidate)

- A matched oil, sharpening stone, weightstone, poison or class imbue shows its own timer once per hand. A generic icon can still track an uncovered layer alongside it. Both hosts use the selected layer for its icon and countdown.
- ??????????????????????????????????????????????????????????????????????????

# v0.2.2

## English

- Show or hide the addon panel in settings, with Shift + left-click on the minimap button, or with `/fcc toggle`, `/fcc show` and `/fcc hide`. For the standalone WA, open the FCC root group's Custom Options and toggle the panel. Inventory and buff tracking continue while hidden.
- Set a row or column limit from 1 to 30, adjust icon spacing, and display weapon coatings on their own or in the same grid as other consumables. Each row stays centered. Protected layout changes take effect after combat.
- To adjust how many consumable types appear, toggle Defensive & Survival, Special Buff, or Combat Consumables. Core recommendations stay available.

## 简体中文

- 在插件设置中切换面板显隐，也可以按住 Shift 左键点击小地图图标，或输入 `/fcc toggle`、`/fcc show`、`/fcc hide`。WA 用户可在 FCC 根组的「自定义选项」中勾选或取消显示面板。隐藏期间仍会更新库存与增益。
- 可将行数或列数上限设为 1～30，调整图标间距，并选择让武器涂层单独排列或与药剂合并排列。每行图标自动居中，受战斗保护的布局调整在脱战后生效。
- 想调整显示的消耗品种类，可分别勾选「防御与生存消耗品」「特殊增益消耗品」「战斗消耗品」。核心推荐始终保留。

# v0.2.2-beta.1 (review candidate)

- Show or hide the addon panel in settings, by Shift-left-clicking the minimap button, or with `/fcc toggle|show|hide`. The independent WA offers a persistent panel switch in root Custom Options.
- Both hosts center each row using the same grid calculation. Choose column or row limits from 1 to 30, spacing, and a separate or combined weapon section. Protected layout changes wait for combat to end.
- 新增面板显隐、固定行数／列数和武器独立排列；隐藏后仍更新库存与增益。候选版等待国服实机验收。

# v0.2.1

## English

- **Choose how many types of consumables appear.** In `/fcc` or the FCC group's Custom Options in ForeverAuras, turn Defensive & Survival, Special Buff, and Combat Consumables on or off. Defensive and Special start enabled. Combat starts disabled. Core recommendations stay available.
- Empty bags now show eligible consumables for your spec. Hover a recommendation to see alternatives, stock, stat gains, and where to obtain the item.
- Covers 28 talent and form profiles. The project owner accepted the beta.2 candidate in the Chinese Forever client.

## 简体中文

- **按需增减显示的消耗品种类。** 在 `/fcc` 或 ForeverAuras 的 FCC 根组「自定义选项」中，勾选或取消「防御与生存消耗品」「特殊增益消耗品」「战斗消耗品」。前两类默认开启，战斗类默认关闭，核心推荐始终参与显示。
- 空背包也能查看适合当前专精的备战清单。悬停可查看同类备选、库存、属性收益和获取途径。
- 覆盖 28 种专精与形态，beta.2 已在国服无限客户端验收。

# v0.2.1-beta.2

- Empty bags now show one eligible choice per purpose or weapon hand. Core picks, optional survival, special buffs and combat supplies use the same engine and settings in both hosts. Tooltips distinguish preference, stock, specific acquisition routes and unconfirmed sources.
- Preserves tank mitigation, specialization-specific core quest rewards, active-buff coverage, native item bindings and all 55 display identities. The previous burst/emergency choices carry forward until the player changes the combined setting. See the [migration notes and comparison](docs/shopping-review.md).
- 空背包也可以查看团本准备清单。防御与生存、特殊增益默认开启，战斗消耗品默认关闭。已生效的隐藏增益仍参与计算，未使用的隐藏候选不会占用属性或互斥组。
- 插件与 WA 使用同一核心、保留历史开关、布局及 UID。新增 28 种专精的实际可见行对照、暗牧库存与增益变化以及宿主选项迁移测试。此候选待实机验收。

# v0.2.1-beta.1 (review candidate)

- Reviewed all thirteen December 8 NGA tables against pinned Forever data. Adds four item identities, defensive and mana alternatives, separate melee/ranged AP and true per-hand coating identification. Both hosts share the reviewed engine. [Full delta and outstanding client checks](docs/nga-raid-review.md)
- 为 28 种专精／形态补全团本战备，增加四种物品、猎人与猫德续航、复合防御增益去重及武器附魔识别。候选版待国服实机验收。

# v0.2.1-rc.1 (local test candidate)

- Caster DPS now prefers Elixir of the Night Owl when its Intellect is useful. All five crit elixirs are eligible for missing-stock suggestions at the appropriate level. Healers retain specialization-specific Intellect or Spirit choices. Melee and tanks prefer a Strength alternative when Mongoose is unavailable. The addon and WA share this selection.
- 法系输出在智力有收益时默认首选夜枭。五种暴击药剂均可按等级提示补货；治疗保留各专精的智力或精神偏好，近战和坦克缺少猫鼬时优先考虑力量药剂。仍按实际库存与已有增益调整。

# v0.2.0

The project owner tested v0.2.0-beta.1 in the Chinese WoW Forever client and approved it for stable release. This release ships the tested addon, WA and December 8 recommendation data for all 28 talent and form profiles.

项目维护者已完成国服实机测试，确认 v0.2.0-beta.1 可发布为正式版。v0.2.0 沿用本次验收的插件、WA 及 12 月 8 日的推荐数据，覆盖 28 种天赋与形态组合。

# v0.2.0-beta.1

- Generates 28 talent/form profiles for all nine Forever classes from pinned WoWSims presets, item and spell data, FCC overrides and the December 8 launch-phase review. Item tooltips identify preset, role and situational choices. Published third-party simulation gains and market rankings are excluded pending evidence and permission.
- Adds mana runes, defensive potions and specialization-specific weapon imbues. Tracks poison/imbue and oil/stone layers separately. Recognizes alternative food buffs by spell ID and preserves the unknown state for restricted auras.
- Adds a weekly review workflow, reproducible generation and data integrity checks. Runtime changes are shared by the addon and independent WA.
- Coverage, phase restrictions, rating definitions, simulation conditions, update commands and outstanding CN client checks are documented in both READMEs and the [source audit](docs/consumable-data.md).

加入基于 WoWSims Forever 的推荐数据，覆盖 27 棵天赋树及 28 种天赋／形态组合。新增回蓝符文、防御药水和专精灌注。按物品与法术 ID 识别备选增益，保留战斗受限时的未知状态。当前阶段快照收录 210 个 ID；没有可靠授权的收益百分比和缺少依据的价格排名不会显示。本版为 Beta，尚待国服实机验收。

# v0.1.1

- Both the addon and WA show Blizzard's full item tooltip for the primary and alternate consumable. Out-of-stock recommendations show the quality-colored item name and a red zero-stock notice. Inventory, remaining charges, specialization, gains, acquisition hints and actual bindings stay visible as item data loads.

Addon 和 WA 均显示首选及备选消耗品的原生物品说明。缺货时，顶部显示品质着色的推荐物品名称，并以红字提示库存为零。异步加载物品说明时仍可查看专精、收益、库存、获取提示和实际绑定。

# v0.1.0

- Adds a potion button to the minimap. Left-click to open FCC settings and right-click to lock or unlock the consumable icon group. The tooltip, chat message and settings checkbox follow the same lock state.
- Drag the button around the minimap. Its position and visibility survive reloads. Existing installations retain their settings and start with the button visible.
- During combat, a settings request opens once after combat ends. Protected layout changes wait for combat to end.
- Registers a launcher with the bundled LibDataBroker and LibDBIcon libraries so minimap collectors can discover it. Existing visibility and angle settings migrate on upgrade.
- Both hosts display remaining uses for charged consumables. The tooltip reports physical quantity and charges, or labels the item-count fallback when charges cannot be read.

新增小地图药剂按钮：左键打开设置，右键切换图标组锁定并在聊天栏提示。拖动可保存位置，输入 `/fcc` 可隐藏或重新显示按钮。升级保留已有配置。战斗期间请求打开的设置会在脱战后打开一次。

小地图按钮使用标准注册接口供收纳插件发现。Addon 和 WA 均按同种物品的实际剩余次数显示武器油库存，次数不可读时在提示中注明回退至物品数量。

# v0.1.0-beta.1

- Promotes the tested alpha.2 UI to Beta. The project owner confirmed in the Chinese WoW Forever client (interface 16001) that settings text renders and consumable icon labels no longer overlap.
- Packages and verifies the addon ZIP for both main and tag builds, including tagged branch tips. Publication retries reuse existing assets and guard the CurseForge upload.
- Includes the independently built WA import. The addon uses the existing SavedVariables schema.

国服实机验收通过：设置文字正常显示，消耗品图标文字不再重叠。本版沿用 alpha.2 的功能及配置，发布渠道升级为 Beta。

# v0.1.0-alpha.2

- Fill all native settings text at creation and on canvas refresh. Language changes immediately update titles, option values and buttons.
- Category labels start hidden. Enable them in `/fcc` for a single line below each icon. Hover for the full category and item details.
- The default gap is 6 UI pixels, adjustable from 0 to 24. Each row stays centered, with room for captions at every addon scale.

设置页首次打开即可显示文字，切换语言会立即刷新。图标默认隐藏分类，可在 `/fcc` 中开启图标下方的单行标签。间距默认为 6，可在 0–24 之间调整。升级保留已有配置。

# v0.1.0-alpha.1

- First native addon for World of Warcraft Forever 1.60.1, interface 16001.
- Shares a pinned Lua catalogue and recommendation engine with the independently built ForeverAuras import. Includes both English and Simplified Chinese.
- Adds two centered icon rows, bag and buff tracking, real-time expiry alerts, main/off-hand coating actions and native settings under `/fcc`.
- Tested offline against Lua 5.1, identical-input host comparisons and the conflicting-clock Shadow Power regression. In-game acceptance is pending.

首个独立插件 Alpha，与独立构建的 WA 共享同一份 Lua 核心。支持两行图标、属性收益与库存提示、主副手涂层、真实时间倒计时及中英文设置。已通过离线回归，实机验收待完成。
