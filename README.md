# Offline Mini Games

Five small, single-player Flutter games for Android and web. Game state and preferences are stored on the device; no account or API key is required to play.

This is an initial open-source release of existing game projects. It does not claim a user base, community adoption, or affiliation with Google. Public Android builds use example application identifiers, independent of store distributions.

| Game | Gameplay | App directory |
| --- | --- | --- |
| Blockwell | Drag-and-place block puzzle with row and column clearing | [`apps/blockwell`](apps/blockwell) |
| Minegrid | Minesweeper with difficulty settings and progression | [`apps/minegrid`](apps/minegrid) |
| Color Pour | Water-sort puzzle with generated levels | [`apps/colorpour`](apps/colorpour) |
| Snake Trail | Snake game with daily runs and arcade progression | [`apps/snaketrail`](apps/snaketrail) |
| Memora | Memory-match card game with levels and unlocks | [`apps/memora`](apps/memora) |

## Quick start

Validated SDK baseline: **Flutter 3.41.5 / Dart 3.11.3**. Each app has its own dependency lockfile.

```sh
git clone https://github.com/JOC-studio/offline-mini-games.git
cd offline-mini-games/apps/minegrid
flutter pub get --enforce-lockfile
flutter run -d chrome
```

Replace `minegrid` with any directory in the table. For Android, install the Android SDK, use JDK 17 or a compatible configured JDK, connect a device or start an emulator, and run:

```sh
flutter devices
flutter run
```

Dependencies need to be downloaded before the first build. Android gameplay is local. The web version needs an initial page load, and its hosting/renderer setup can require network access; this repository does not claim an installable offline PWA. Opening a privacy or other external link also requires network access.

## Validate and build

From an app directory:

```sh
flutter pub get --enforce-lockfile
flutter analyze --no-fatal-infos
flutter test
flutter build web --release
flutter build apk --debug
```

`--no-fatal-infos` keeps analyzer errors and warnings fatal while allowing informational notices. CI runs analysis, the existing test suite, and a web release build for every game. Android output is for local testing; this repository does not include store-ready packages.

On PowerShell, validate all apps with:

```powershell
./scripts/check.ps1
```

## Android release signing

Debug builds use the local Android debug key. Store release signing is not included. If you distribute a fork, choose your own application ID and signing key. Each app's Gradle configuration can read a **local, ignored** `android/key.properties` containing `storeFile`, `storePassword`, `keyAlias`, and `keyPassword`. Without it, release output is unsigned.

Never commit keystores, passwords, service-account files, API tokens, or local SDK paths. The source release uses a new Git history and does not include private store records or production credentials.

## Project layout

Each app contains `lib/game` for gameplay, `lib/screens` for UI, `lib/services` for local persistence/progression, and `test` for the existing checks. Fonts are bundled under `assets/google_fonts`; Android and web platform projects are included.

See [CONTRIBUTING.md](CONTRIBUTING.md) for contribution steps and [PRIVACY.md](PRIVACY.md) for data handling.

## License

Original application code is available under the [MIT License](LICENSE). Third-party fonts, Gradle wrapper files, Flutter-generated scaffolding, and package dependencies retain their own licenses. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

---

## 中文说明

这是五款单机小游戏的首次开源合集：方块拼图、扫雷、倒水排序、贪吃蛇和记忆配对。每款游戏都是独立 Flutter 工程，支持 Android 和网页构建；游戏进度保存在本机，不需要登录账号或配置 API 密钥。

推荐使用上方已经验证的 Flutter/Dart 版本，在任一 `apps/<游戏>` 目录执行 `flutter pub get --enforce-lockfile`、`flutter test` 和 `flutter run`。首次下载依赖、加载网页版本及访问外部链接需要联网。

公开版本采用示例 Android 包名，已移除原发行账户配置、签名信息及本机路径。原应用代码采用 MIT 许可；字体等第三方文件遵循各自许可。项目为新公开发布，不宣称已有广泛用户或社区维护规模。
