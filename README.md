# 森息（SenXi）V3 — macOS 菜单栏多城空气与微气候桌面件

> 森林墨绿，畅快呼吸。原生 Swift + SwiftUI + MapKit 打造的 Apple Silicon（`arm64`）macOS 菜单栏常驻应用，零后端、免配置开箱即用。

## V3 核心特性

- **极简原生菜单栏常驻**：不在 Dock 栏占图标，顶部菜单栏以「天气图标 + 城市 + 温度 · 空气」清爽呈现（无多余彩点），左键秒开 `420pt` 浮窗，右键支持快捷刷新、打开地图与退出。
- **沉浸式 13 态天穹画幅**：原生 SwiftUI `TimelineView + Canvas` 渲染晴空微光、少云/多云/厚阴流云、江南细雨/倾盆大雨（含水花涟漪）、雷阵雨分形闪电、轻盈小雪/纷飞大雪、晨雾、轻霾、清朗星夜（发光星芒 + 弯月 + 偶发流星）、清风丝带；切换底部抽屉标签时动画丝滑延续不断层，收起浮窗自动零耗电暂停。
- **四时段自动流转主题**：顶栏一键在「随时间自动流转（清晨晨露青岚 / 白昼宣纸墨绿 / 薄暮晚霞暖宣 / 深夜深松夜色）」「始终宣纸浅色」「始终深松夜色」之间切换。
- **空气与天气融合设计**：多城卡片（最多 5 城）一眼同看温度、标准中文天气词与空气等级；详情卡整合空气质量与 6 档分级色带、体感/湿度/风力/紫外线、极简「衣 · 窗 · 行」生活建议，以及「24h 温度曲线 + 日出日落弧线 / 空气分指数明细 / 近 5 日温差标尺」三段抽屉。
- **农历与二十四节气印记**：内置零依赖中国农历与二十四节气计算引擎。
- **全国 34 省 120+ 城市 + 双引擎联网中文搜索**：输入省份名（如「贵州」）秒出全境主要城市，同时接入 Open-Meteo + OpenStreetMap Nominatim 双引擎中文搜索全国县市与海外城市。
- **独立 Apple MapKit 实时气候地图窗**：按需展开，左侧多城共享标尺温差对比，右侧原生苹果地图叠加 AQICN 实时透明空气瓦片（综合 AQI / PM2.5 / 纯净地图）。
- **缓存优先 + 离线韧性**：逐城独立 JSON 原子缓存实现秒开，15 分钟后台刷新 + Mac 合盖唤醒/断网恢复自动补刷；可选切换 AQICN 网页 / WAQI 免费 Token / 和风天气 API。

---

## 一键推送 GitHub 并自动产出 M1 `.dmg` 安装包

1. 在 GitHub 新建一个空仓库（例如 `SenXi`）。
2. 在本目录 `D:\APP\天气软件\SenXi` 运行：
   ```bash
   git init
   git add .
   git commit -m "feat: SenXi V3 native macOS menu bar app"
   git branch -M main
   git remote add origin https://github.com/<你的用户名>/<仓库名>.git
   git push -u origin main
   ```
3. 打开 GitHub 仓库的 **Actions** 页，等待 `Build macOS (arm64)` 自动跑完单元测试与打包（约 1–2 分钟），在底部 **Artifacts** 下载 **`SenXi-macOS-arm64`**，里面即包含 **`SenXi-macOS-arm64.dmg`**。
   - 如需自动生成 GitHub Release，推送一个版本标签即可：`git tag v1.0.0 && git push origin v1.0.0`。

## M1 / Apple Silicon Mac 安装指引

1. 双击 `SenXi-macOS-arm64.dmg`，将 **`SenXi.app`** 拖进 **`Applications`（应用程序）**。
2. 首次打开前在 Mac 终端执行一行解除隔离属性（自用 Ad-hoc 签名无需付费开发者账号）：
   ```bash
   xattr -cr /Applications/SenXi.app
   ```
3. 双击启动，查看屏幕右上角菜单栏即可使用；可在浮窗设置中开启「开机自动启动森息」。
