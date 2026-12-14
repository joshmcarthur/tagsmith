# TagSmith

A small SwiftUI app that writes a URL to an NFC tag. You scan a QR code, approve the URL and check that
it loads. Then you tap a tag, and the app writes the URL, reads it back and, if you want, locks the tag.

## What it's for

I wrote TagSmith to speed up provisioning tags for [Virtualtrails](https://virtualtrails.app), which
uses printed QR codes and NFC tags that open a URL on a phone. Each tag goes through the same routine:
read the URL from its QR code, check that the page works, write the URL to a blank tag, confirm the tag
holds it, and lock the tag so nobody can change it. Doing that by hand in a general NFC app is slow and
easy to get wrong, so TagSmith runs the whole routine in one pass.

It doesn't depend on any Virtualtrails code, and it writes any `http(s)` URL.

## The steps

1. Scan a QR code. The app accepts only `http` and `https` URLs.
2. Approve the URL. The app warns if the scheme isn't `https`, or if the scheme or host isn't
   lowercase, but it never changes the URL. (Some Android cameras show a QR code with an uppercase
   `HTTPS://` scheme as plain text.)
3. Check the URL. The app requests it and follows redirects, and a 2xx response passes. If the check
   fails, you can retry, rescan, or continue anyway.
4. Tap a tag. One NFC session does the rest:
   - checks that the tag supports NDEF, isn't locked and is big enough
   - writes the URL as an NDEF URI record (skipped if the tag already holds it)
   - reads the tag back and compares it with the approved URL
   - locks the tag, if "Lock after verified write" is on (it is by default)
   - checks that the tag now reports read-only

**Locking is permanent.** If a lock fails, tap the same tag again and the app skips the write and locks it.

## Requirements

- An iPhone 7 or newer for NFC. QR scanning needs an A12 chip or newer. iOS 17 or newer.
- A paid Apple Developer team, because the NFC Tag Reading capability isn't available to free teams.
- Xcode 16 or newer and [XcodeGen](https://github.com/yonaskolb/XcodeGen).
- A real device. NFC and the camera don't work in the Simulator.

## Building it

```bash
brew install xcodegen
echo "DEVELOPMENT_TEAM = YOUR_TEAM_ID" > Config/Local.xcconfig
xcodegen
open TagSmith.xcodeproj
```

`project.yml` is the source of truth for the Xcode project, `Info.plist` and the NFC entitlement, so
the generated files aren't committed. Change the bundle identifier in `project.yml` if it clashes with
your own.

Run the unit tests (URL validation and NDEF payload encoding) with:

```bash
xcodebuild -project TagSmith.xcodeproj -scheme TagSmith \
  -destination 'platform=iOS Simulator,name=iPhone 17' test
```

The unit tests don't cover the camera or NFC code, which need a device, or the live URL check, which
needs a network.

## Licence

MIT. See [LICENSE](LICENSE).
