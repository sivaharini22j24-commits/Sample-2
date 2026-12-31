# APK downloads

APK files are generated artifacts; do not edit them by hand.

## Download from GitHub Actions

Every push to `main` that changes the Flutter app, this README, or the Android
APK workflow builds a debug APK and publishes it as a 14-day Actions artifact.

1. Open the repository's **Actions** tab and select the latest successful
   **Build Android APK** run.
2. Download the `skill-prerequisite-map-debug-apk` artifact from the run
   summary. The downloaded ZIP contains `app-debug.apk`.

With GitHub CLI, get the latest run ID and download its artifact:

```powershell
gh run list --workflow android-apk.yml --limit 1
gh run download <run-id> --name skill-prerequisite-map-debug-apk
```

This debug APK is intended for testing, not Play Store distribution. To build
a signed release APK, follow [the release guide](../docs/release.md).
