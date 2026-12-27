# MediRemind — Medicine Reminder & Health Tracker 💊

MediRemind is a Flutter-based Android app that helps users manage medicines, receive reliable alarm-style reminders, track dose history, and monitor adherence. It also includes a Gemini-powered AI Assistant that provides general, context-aware guidance about medicine schedules and adherence (not medical diagnosis or prescription).

> Built as a Mobile Application Development (MAD) semester project.

## Features

### Medicine & Reminder Management
- Add, edit, delete, and activate/deactivate medicines
- Store medicine details: name, type (tablet/capsule/syrup/injection/drops/other), dosage, instructions, notes, start/end date, frequency
- Multiple reminder times per medicine
- Alarm-style reminders with sound, vibration, and full-screen intent
- In-app alarm screen with actions: **Taken / Snooze / Skip**

### Tracking & Insights
- **Home dashboard**: greeting, today’s progress, next dose, and today’s timeline
- **History**: dose log with statuses (Taken / Skipped / Missed / Upcoming)
- **Calendar view**: date-wise dose tracking
- **Insights**: adherence rate, taken/missed/skipped counts, weekly chart, and personalized tip

### AI Assistant (Gemini)
- In-app AI chat for medicine schedule/reminder/adherence help
- Context-aware responses using app data (active medicines, today summary, next dose, profile name)
- Safety-first behavior: disclaimer shown in UI; assistant is instructed **not** to diagnose, prescribe, or change dosage
- Gemini API key is entered by the user in-app and stored locally on the device (not hardcoded)

### App Settings
- Profile (name, age, emergency contact)
- Notification/alarm preferences (sound, vibration, full-screen, snooze)
- Theme mode (system/light/dark)
- Local data reset/clear options

## Tech Stack

- **Framework:** Flutter (Dart), Material 3
- **State Management:** Provider (`ChangeNotifier`)
- **Local Database:** sqflite (SQLite)
- **Local Settings:** shared_preferences
- **Notifications/Alarms:** flutter_local_notifications, timezone, flutter_timezone
- **Permissions/Intents:** permission_handler, android_intent_plus
- **AI:** Gemini REST API via `http`
- **AI UI:** flutter_markdown

## Project Structure

```text
lib/
  main.dart                         # App entry, init, provider wiring, alarm payload handling
  models/                           # Medicine, reminder, dose history, profile, enums
  data/                             # SQLite database + SharedPreferences store
  services/                         # Notification/alarm service + Gemini AI service
  providers/                        # AppProvider (central app state/business logic)
  screens/                          # UI screens (home, medicines, alarm, AI assistant, etc.)
  widgets/                          # Reusable UI components
  theme/                            # App theme/colors
  utils/                            # Date/time helpers
android/                            # Android config, permissions, resources
```

## Getting Started

### Prerequisites
- Flutter SDK installed
- Android SDK / Android Studio
- An Android device or emulator (Android 8.0+ / minSdk 26)

### Installation

1. Clone the repository:
   ```bash
   git clone https://github.com/Sami-009/MediRemind-App.git
   cd MediRemind-App
   ```

2. Install dependencies:
   ```bash
   flutter pub get
   ```

3. Run the app:
   ```bash
   flutter run
   ```

### Build APK

```bash
flutter build apk --release
```

The release APK will be generated at:
`build/app/outputs/flutter-apk/app-release.apk`

## Gemini AI Setup (Required for AI Assistant)

The AI Assistant needs a Gemini API key.

1. Create a Gemini API key from [Google AI Studio](https://aistudio.google.com/).
2. Open the app and go to **AI Assistant**.
3. Tap the **key icon** and paste your API key.
4. Start chatting (internet connection required).

**Security note:** Do not hardcode your API key in the source code and do not commit it to GitHub. This app stores the key locally on the device via SharedPreferences.

## Android Permissions

The app uses the following Android permissions/features:
- `POST_NOTIFICATIONS` — show reminder notifications
- `SCHEDULE_EXACT_ALARM` / `USE_EXACT_ALARM` — trigger reminders at exact times
- `USE_FULL_SCREEN_INTENT` — show alarm screen for urgent reminders
- `VIBRATE`, `WAKE_LOCK` — alarm behavior
- `RECEIVE_BOOT_COMPLETED` — reminder re-registration support
- `INTERNET` — Gemini AI Assistant API calls

> For best alarm reliability, allow notifications/exact alarms and disable battery restrictions for the app (varies by device).

## Screenshots

_Add screenshots here (recommended for portfolio/GitHub):_

- Home Dashboard
- Add/Edit Medicine
- Alarm Screen
- History
- Calendar
- Insights
- AI Assistant

## Notes / Limitations

- The AI Assistant provides **general information only** and is **not a substitute for professional medical advice**.
- Alarm behavior can vary by Android manufacturer due to battery optimization and background restrictions.
- This project is intended for educational/demo purposes.

## Future Improvements

- Cloud backup/sync
- Caregiver/family notifications
- Medicine refill reminders
- Multi-language support
- Better offline AI/ML features (e.g., medicine label OCR)

## Author

**Sami Ullah**  
GitHub: [Sami-009](https://github.com/Sami-009)

## License

This project is for educational purposes. Add a license if you plan to distribute it publicly.
