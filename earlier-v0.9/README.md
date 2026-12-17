# Lumina v0.9

This early SwiftUI and SwiftData project by GitHub user `swonyu` is a timestamp list. Tap **Add Item** to create an item, select it to view the time, or remove a test item from the list. It has a separate local store and contains no coaching features. The later [Lumina app](../README.md) lives one directory up.

Open [LuminaPrototype.xcodeproj](LuminaPrototype.xcodeproj) in Xcode and select the `LuminaPrototype` scheme with an iOS 26.5 or newer simulator. Use your own bundle identifier and team to sign a device build.

Run `swift test` from this directory on macOS to check a timestamp round trip in memory. The test uses a fixed date and creates no persistent user records.
