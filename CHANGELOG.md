# Unreleased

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
