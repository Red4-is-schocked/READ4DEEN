# Read4Deen (SwiftUI)

iOS app (iOS 16+) built with SwiftUI.

- Prayer times for your current location (Aladhan API), live countdown to the next prayer
- Luxury gold and dark-green design with smooth animations
- 114 surahs with search and "continue reading"
- Arabic (Uthmani) text only, no translation
- Full-surah audio recitation (Mishary Alafasy), keeps playing in background
- Bookmarks per ayah (button at the top of the Quran tab), adjustable Arabic text size
- Works offline for any surah you have already opened
- **Dhikr tab**: tasbih and istighfar counters (targets, rounds, lifetime total, haptics)
- **Quotes tab**: a random ayah (Arabic only) every time you open the tab, with save and share. Pick a mood to get a matching verse (AI helps if you describe how you feel), and design an Instagram story with translation
- **Rafiq tab**: a Muslim AI friend powered by Gemini. Questions outside Islam and deen get an angry face and no answer. Chats are saved on the phone, and Rafiq replies in the language you write in
- **Settings** (gear on the Home screen): theme (system / light / dark), app language (English, Arabic, French, Turkish, Urdu, Indonesian), Gemini API key

Data: https://alquran.cloud (text and audio are fetched, never retyped).

## Build the IPA on GitHub

1. Create a new GitHub repo and upload everything in this folder (including `.github`).
2. Push to `main`. The "Build IPA" workflow runs (or run it from the Actions tab).
3. When it finishes, download the `Read4Deen-ipa` artifact: it contains `Read4Deen.ipa`.

The IPA is unsigned. Sign and install it with AltStore, Sideloadly, or similar.

The Xcode project is generated from `project.yml` by XcodeGen during the build.
To change the bundle ID, edit `PRODUCT_BUNDLE_IDENTIFIER` in `project.yml`.

## Gemini API key (Rafiq)

Do not put the key in the code or in the GitHub repo. Open the app, tap the gear on Home, paste the key
(free at https://aistudio.google.com/apikey) and tap Save key. It is kept in the iOS Keychain on the phone.
The model name in Settings defaults to `gemini-flash-latest`; change it there if Google renames models.

## Hidayah tab, Liquid Glass and colour themes
- New **Hidayah** tab: Qibla compass, Khatma planner, prayer tracker, morning and evening adhkar, Ramadan.
- Floating glass tab bar and glass cards. Real Liquid Glass needs iOS 26 (the workflow builds on `macos-26`); older iPhones get frosted glass.
- Settings > Appearance > Colour theme: Emerald, Royal Blue, Burgundy, Matte Black (all with gold).
