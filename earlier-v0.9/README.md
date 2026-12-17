# Lumina v0.9

This early SwiftUI and SwiftData project by GitHub user `swonyu` is a timestamp list. It has a separate local store and no coaching features. For the six-tab journal, open the [later Lumina app](../README.md) one directory up.

Open [LuminaPrototype.xcodeproj](LuminaPrototype.xcodeproj) in Xcode and select the `LuminaPrototype` scheme with an iOS 26.5 or newer simulator. Use your own bundle identifier and team to sign a device build.

1. Tap **Add Item** twice, a few seconds apart. Select a row and compare the time in the list with the detail view.
2. Use **Edit** to remove one test item. Reopen the app on the same simulator and look for the remaining row.

The [list](App/ContentView.swift) reads from a [SwiftData store on disk](App/LuminaPrototypeApp.swift). **Local storage unavailable** means the app could not open that store. An empty list means it opened without any items to show.

Run this in the `earlier-v0.9` directory with Swift 6 on macOS 14 or later.

```sh
swift test
```

The [timestamp test](Tests/LocalItemTests.swift) inserts a fixed date, saves it and checks that the fetched date matches. It runs in memory, so a successful test leaves the app’s list alone.
