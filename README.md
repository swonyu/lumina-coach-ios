# Lumina

Lumina is an experimental SwiftUI and SwiftData wellness journal for iPhone and iPad. The six tabs cover Home, Workouts, Nutrition, Coach, Progress and Check-in. The original app and the [earlier v0.9 prototype](earlier-v0.9/README.md) are by GitHub user `swonyu`.

## Try it

Open [Lumina.xcodeproj](Lumina.xcodeproj) in Xcode, select the `Lumina` scheme and choose an iOS 26.5 or newer simulator. The included project uses Swift 5 language mode. A device build needs your own team and bundle identifier. Run `xcodegen generate` only if you want to regenerate the project from `project.yml`.

1. In Nutrition, log a sample meal. In Workouts, add a practice entry.
2. Open Check-in, adjust the sliders and save. On smaller screens, look under More for the remaining tabs.
3. In Coach, try “I’m tired” for a reply from the original local rules.
4. In Progress, try a disposable test image. The app stores a copy of selected photo data with the local log.

The app starts without a sample profile or activity history. Some goals and plan features still expect a profile. The home streak, scores, durations and advice include illustrative values and rules. Photo prompts can reference notes and dates without analyzing image content. Use synthetic examples for evaluation. This prototype cannot assess health or determine whether a workout is safe.

## Data and integrations

- SwiftData stores entries, coach memories and selected images in the app container. They may persist between launches and be included in device backups. The project contains no stored user records.
- [CoachConfiguration](Core/CoachConfiguration.swift) supplies no endpoint or credential and ignores shell variables. The original optional chat client remains in the source. The included app uses local replies. A connected version would require a separate review of consent, access control and the profile, history and notes sent in requests. Keep provider secrets off the device.
- Health access, shared app group storage and automatic background services are disabled. The app does not request notification access at launch. Source for settings, local reminders, widgets, Live Activities and voice notes remains available. Some views have no route from the six tabs. No widget extension or signing entitlements are bundled.
- The voice-note view requires explicit microphone and speech permission and a language that supports on-device recognition. The recording is temporary. Choosing Send saves the transcript in local coach memory.
- The English and Arabic resources cover the original localized controls. Some labels, replies and sample copy remain in English. Settings, data export and deletion controls are incomplete.

## Local checks

Run `swift test` from this directory on macOS with a compatible Xcode installation. Tests cover the 14-model in-memory schema, meal persistence, the local fatigue reply, score bounds, plan thresholds and goal progress. They use synthetic input and require no account, phone, health records or remote service.

The [earlier project](earlier-v0.9/README.md) has its own scheme, model and tests. Build it separately.
