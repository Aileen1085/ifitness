# iFitness · 健身日记

把训练、饮食、饮水和体重记在同一天。iFitness 是一款用 Flutter 开发的轻量健身记录 App，个人记录保存在本机，打开即可使用。

<img src="docs/images/home.png" alt="iFitness 首页，展示今日训练计划、饮水、饮食、体重和本周训练" width="320">

首页截图使用演示数据。

## v0.1.1 功能

- **动作库**：44 个内置动作，其中 8 个是拉伸。可按名称、部位和器械筛选，支持自定义动作。内置动作有离线插画动图、动作要点和正反面肌群图。
- **训练计划与记录**：设置每周训练日，以及动作的配重、次数、组数或时长。开练后逐组记录，退出后可续记草稿。正握高位下拉支持宽距和窄距，配重历史按握距查看。
- **健身日历与日报**：按月查看训练天数、场次和组数。点已训练日期可查看日报，历史记录支持补录和编辑。
- **饮食与营养周报**：内置 85 种食品，可按份量换算，也可联网搜索包装食品。记录每日热量、碳水、蛋白质和脂肪。可选减脂、维持体重或增肌，生成可手动调整的参考目标。周报展示每天的摄入和目标差值。
- **运动热量联动**：可填写手表记录的单场活动热量，也可根据已有训练数据估算。开启联动后，当天热量目标和预计缺口会随已记录的训练更新。
- **饮水与体重**：支持快速记水、每日目标、定时或间隔提醒，以及体重记录和近 7 日趋势。

## 本机运行

开发环境使用 Flutter 3.50.1。Android 构建使用 JDK 17 或 21 和 Android SDK 36。iOS 构建使用 macOS 和 Xcode，并为目标设备配置签名。

在仓库根目录运行：

```sh
flutter pub get
flutter run
```

### 检查与打包

```sh
flutter analyze
flutter test
flutter build apk --release --target-platform android-arm64 --split-per-abi
```

ARM64 测试包生成在 `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`。仓库配置使用开发签名构建试装包，应用商店发布需要配置正式签名。

## 数据与素材

- 训练、饮食、饮水、体重和设置存储在设备上的 SQLite 数据库。动作封面、关键帧、动图和肌群图随包提供。
- 内置食品以每 100 g 展示已收录的营养成分。主动点选「联网搜包装食品」时，查询词会发送给 Open Food Facts。 [USDA 食品数据](https://fdc.nal.usda.gov/download-datasets/) · [Open Food Facts](https://world.openfoodfacts.org/)
- 体重趋势按当天最后一次测量展示。营养目标从保存当天起生效。训练联动使用额外训练的活动热量。 [基础代谢估算参考](https://pubmed.ncbi.nlm.nih.gov/2305711/) · [成人运动能耗参考](https://pacompendium.com/wp-content/uploads/2024/02/1_2024-adult-compendium_1_2024.pdf)
- 喝水提醒由系统本地调度，最多预排 56 条，打开 App 时续排。实际送达取决于通知权限和系统省电策略。
- 运动插画和肌群图的制作及来源见 [素材说明](assets/asset_credits.md)。`tool/` 内的 Python 脚本用于从原图和标注重新打包素材，构建 App 时直接使用仓库里的成品。
