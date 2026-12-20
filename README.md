# Read4Deen (SwiftUI)

iOS app (iOS 16+) built with SwiftUI.

- Prayer times for your current location (Aladhan API), live countdown to the next prayer
- Luxury gold and dark-green design with smooth animations
- 114 surahs with search and "continue reading"
- Arabic (Uthmani) text with English translation (Saheeh International)
- Full-surah audio recitation (Mishary Alafasy), keeps playing in background
- Bookmarks per ayah, adjustable Arabic text size, dark mode
- Works offline for any surah you have already opened

Data: https://alquran.cloud (text and audio are fetched, never retyped).

## Build the IPA on GitHub

1. Create a new GitHub repo and upload everything in this folder (including `.github`).
2. Push to `main`. The "Build IPA" workflow runs (or run it from the Actions tab).
3. When it finishes, download the `Read4Deen-ipa` artifact: it contains `Read4Deen.ipa`.

The IPA is unsigned. Sign and install it with AltStore, Sideloadly, or similar.

The Xcode project is generated from `project.yml` by XcodeGen during the build.
To change the bundle ID, edit `PRODUCT_BUNDLE_IDENTIFIER` in `project.yml`.
