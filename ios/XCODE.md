# Test in Xcode (recommended)

1. One-time setup:
   ```bash
   export PATH="$HOME/flutter/bin:$PATH"
   cd /Users/jeff/Projects/homelife
   flutter pub get
   cd ios && pod install && cd ..
   ```

2. Open **`ios/Runner.xcworkspace`** (not `Runner.xcodeproj`).

3. Select the **Runner** scheme → a physical iPhone or simulator → **Product → Run** (⌘R).

4. Optional API (local backend):
   - In Xcode: **Runner** target → **Build Settings** → search `DART_DEFINES` or edit **Run** scheme → **Arguments** → add:
   - `API_BASE=http://127.0.0.1:8080` (simulator; use your Mac LAN IP on device)

   Or run from terminal (also builds pods):
   ```bash
   flutter run -d ios --dart-define=API_BASE=http://127.0.0.1:8080
   ```

5. Capabilities (already in `Runner.entitlements`): **Sign in with Apple**, **HealthKit**. Enable the same in [Apple Developer](https://developer.apple.com) for `com.homelife.homelife`.

6. Debug without Apple ID: on the sign-in screen use **Dev sign-in** (requires API `AUTH_ALLOW_MOCK=true`).