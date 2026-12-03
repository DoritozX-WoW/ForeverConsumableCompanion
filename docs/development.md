# 维护与发布

## 共享源码

`Shared/Database.lua` 是发布线的目录数据，`Shared/Engine.lua` 负责职业与天赋、属性覆盖、互斥、库存筛选及收益计算。`Shared/WeaponEnchants.lua` 读取 Forever 原生涂层接口。`Shared/Actions.lua` 复用客户端物品模板并格式化提示。数据取自原 WA 源码编译器的本次运行，初始 Git SHA 位于 `Shared/migration-revision`。目录和算法的后续修改只提交到 Shared。

先提交共享源码修改，再用 `git rev-parse HEAD` 的完整输出更新根目录的 `shared.lock` 并提交。两个构建入口都调用 `scripts/shared.py`，逐文件核对锁定提交的 Git blob。GitHub Actions 使用完整历史以解析该提交。适配层的单独变更保留现有指针。

Addon 适配器从 SavedVariables 读取设置，合并事件后调用引擎并绘制原生 Frame 和 Cooldown。WA 适配器从根组读取设置，将事件交给同一引擎，通过 TSU 传递状态给图标。编辑 WA 布局用 `wa/layout.json`，其中只存布局和宿主选项。独立 WA 构建保留自己的组名和 UID。原仓库、导入串及 Wago 发布设置由原项目自行维护。

## 本地构建

从本仓库根目录运行，Python 安装 `lupa==2.8`。参考宿主的 Libs 目录包含 LibSerialize、LibDeflate，其上一级包含 Transmission.lua。

```sh
python scripts/shared.py
lua5.1 tests/addon.lua
python tests/parity.py
python wa/build.py --libs /path/to/ForeverAuras/Libs
luacheck Core.lua UI.lua Settings.lua Shared
/path/to/BigWigsMods/packager/release.sh -d -g forever
python scripts/verify_zip.py .release/*.zip
```

WA 导入串位于 `wa/dist/import.txt`。参考宿主解码后必须逐节点相等。原生 ZIP 由 packager v2.7.0 构建，只含游戏运行文件、来源锁和发布说明。CI 从固定校验和的 ForeverAuras 1.4.22 发布包取得编解码器。

## 回归与发布

一致性测试在两个独立 Lua 5.1 客户端中分别经 TOC 和导入节点的加载入口建立模型。28 个天赋形态组合各运行满库存、等级与稀疏库存、互斥增益和区域变化、受限信息四种场景，比较 44 行的主选、备选、购物建议、优先级、互斥组和显示结果、两档属性收益及实际绑定。

推送 `main` 或提交 PR 会构建两个产物。推送 `v*` 标签会将已测试的 Addon ZIP 发布到 CurseForge 项目 1848049，将相同的 ZIP 和 WA 导入串发布到 GitHub。标签中的 alpha 或 beta 决定发布渠道。发布工作流用仓库 Secret `CF_API_KEY` 访问上传 API，核对 Forever 版本类型 88568 和版本 1.60.1，并保留返回的文件 ID 与 ZIP 校验和。

## 客户端验收

本机 Wow.exe 与 FrameXML 版本均为 1.60.1.71139。参考宿主 1.4.22 与本机安装的 1.4.28 均仅用于 WA 行为参考。暗影之力使用原生 Duration 的真实终点与总时长，和 GetTime 共用时间基准。显示受限时移除旧倒计时并提示未知。C_Item.GetWeaponEnchantInfo 返回的剩余毫秒按手位换算。

进入游戏后可分别加载 Addon 和新 WA，核对相同背包与天赋的推荐。观察暗影之力进入提醒区间及移除时的行为，测试主副手涂层的指定与手选、覆盖确认和取消、战斗内已绑定动作、双天赋和猫熊切换。记录构建号、职业、物品、按键与首条 taint 日志。实机表现与离线测试分别记录。
