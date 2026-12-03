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
