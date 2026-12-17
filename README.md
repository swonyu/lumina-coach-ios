# Lumina

Lumina is an experimental SwiftUI and SwiftData wellness journal for iPhone and iPad. The [meal screen](App/Features/MealLogging/MealLogView.swift) shows the three most recent entries. The [tests](Tests/LuminaTests.swift) save a sample meal in memory. Try the same entry below to check it survives a restart.

The [six tabs](App/ContentView.swift) cover Home, Workouts, Nutrition, Coach, Progress and Check-in. The original app and the [earlier v0.9 prototype](earlier-v0.9/README.md) are by GitHub user `swonyu`.

## Try it

Open [Lumina.xcodeproj](Lumina.xcodeproj) in Xcode, select the `Lumina` scheme and choose an iOS 26.5 or newer simulator. The included project uses Swift 5 language mode. A device build needs your own team and bundle identifier. Run `xcodegen generate` only to regenerate the project from [project.yml](project.yml).

Start with a fresh simulator install and synthetic entries. No account or coach key is needed.

1. In **Nutrition**, enter `Example` as the meal name. Set calories to 150 and protein to 10 g, leave the photo empty and tap **Save Meal**. Look for `Example` and `150 cal` under **Recent Meals**.
2. Stop and reopen the app on the same simulator. Find the entry again in **Nutrition**. A blank name skips the save. The screen also ignores errors from SwiftData, so the confirmation alone cannot tell you if the entry survived a restart.
3. In **Coach**, send `tired`. Look for the word `recovery` in the reply. You can follow the [send action](App/Features/AIChat/RealAIChatView.swift) to the [local response rules](Core/AI/Coach/SmartGrokCoach.swift).
4. Add a practice entry in **Workouts** or change a slider and save in **Check-in**. On smaller screens, look under **More** for the remaining tabs. Use a disposable image if you try **Progress**.

A new store has no sample profile or history. Some goals and plans expect a profile. The home streak, scores, durations and coach responses include illustrative values and rules. This prototype cannot assess health or determine whether a workout is safe.

## Data and integrations

- [SwiftData](App/LuminaApp.swift) stores entries, coach memories and selected images in the app container. They can persist across launches and may be included in device backups. Photo prompts can reference notes and dates without analyzing image content.
- [CoachConfiguration](Core/CoachConfiguration.swift) supplies no endpoint or credential and ignores shell variables. The optional chat client remains in the source. Connecting it would require a separate review of consent, access controls and which profile details, history and notes leave the device. Keep provider secrets off the device.
- Health access, shared app group storage and automatic background services are disabled. The app does not request notification access at launch. The source includes settings, reminders, [widgets](App/Widgets) and [Live Activities](App/LiveActivities). Some views have no route from the six tabs. No widget extension or signing entitlements are bundled.
- The [voice-note view](App/Features/VoiceNotes/VoiceNotesView.swift) requires microphone and speech permissions and a language that supports on-device recognition. The recording is temporary. Sending saves the transcript in local coach memory.
- The [English](App/en.lproj/Localizable.strings) and [Arabic](App/ar.lproj/Localizable.strings) resources cover the original localized controls. Some labels, replies and sample copy remain in English. Settings, data export and deletion controls are incomplete.

## Local checks

From the repository root on macOS 14 or later with a Swift 6 toolchain, run

```sh
swift test
```

The suite checks the 14-model schema, meal persistence in memory, the local fatigue reply, score bounds, plan thresholds and goal progress. It uses synthetic input. The simulator restart above checks persistence on disk separately.

If the only test you see checks a timestamp, you are in [earlier-v0.9](earlier-v0.9/README.md). That project has its own scheme, model and tests. Run the journal tests one directory up.
