# Contributing

Choose one app under `apps/` and keep changes focused. Include the Flutter version, device/browser, reproduction steps and expected behavior when reporting a bug. Remove personal data from logs and screenshots before sharing them.

Before opening a pull request, run:

```sh
flutter pub get --enforce-lockfile
flutter analyze --no-fatal-infos
flutter test
flutter build web --release
```

Add a focused regression test when changing gameplay, persistence or input handling. Keep fonts available locally and retain the matching font license. Do not introduce analytics, advertising, network services or new runtime permissions as incidental changes.

Do not submit credentials, signing keys, account records, local paths, personal contact details or generated build directories. Public app IDs are examples; forks should use their own identifiers and private signing configuration.

Contributions to original app code are made under the repository's MIT License. Third-party code or assets must include their original license and provenance.
