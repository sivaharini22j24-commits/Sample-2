# Android release build

The Android release build requires an upload keystore. The keystore and
`Source-Code/android/key.properties` are ignored by Git; never commit them or
put real passwords in the example file.

1. From `Source-Code/`, install dependencies and regenerate launcher resources:

   ```powershell
   flutter pub get
   dart run flutter_launcher_icons
   ```

2. Create and back up a keystore outside the repository. Run this from
   `Source-Code/` using the JDK `keytool`:

   ```powershell
   keytool -genkeypair -v -keystore "$HOME\skill-map-upload.jks" -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   Copy-Item android\key.properties.example android\key.properties
   ```

   Edit `android/key.properties` with the passwords entered above and set
   `storeFile` to the keystore's absolute path, using forward slashes, for
   example `C:/Users/you/skill-map-upload.jks`. Keep the keystore and passwords
   backed up securely.

3. Analyze, test, and build the signed release APK:

   ```powershell
   flutter analyze
   flutter test
   flutter build apk --release
   ```

   The build fails with a configuration message if release signing properties
   are absent; it never falls back to the debug key.

4. The APK is written to
   `Source-Code/build/app/outputs/flutter-apk/app-release.apk`. To copy it to
   the repository's generated-artifact folder:

   ```powershell
   Copy-Item build\app\outputs\flutter-apk\app-release.apk ..\apk\SkillPrerequisiteMap-1.0.0.apk
   ```

5. Optionally verify the APK signature with Android SDK Build Tools:

   ```powershell
   apksigner verify --verbose --print-certs ..\apk\SkillPrerequisiteMap-1.0.0.apk
   ```
