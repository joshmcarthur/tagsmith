# TagSmith

A small SwiftUI app that writes a URL to an NFC tag. Scan a QR code, approve the URL, check that it
loads, tap a tag, and the app writes the URL, reads it back and (optionally) locks the tag.

## Why this exists

[Virtualtrails](https://virtualtrails.app) uses printed QR codes and NFC tags that open a URL on a
phone. Every tag needs the same steps: copy the URL from its QR code, check that the page works,
write the URL to a blank tag, confirm the tag holds it, and lock the tag so nobody can change it.
Doing that by hand with a general NFC app is slow and easy to get wrong. TagSmith does those steps
in one flow.

TagSmith does not depend on Virtualtrails code. It writes any `http(s)` URL.

## The flow

1. **Scan** a QR code. Only `http` and `https` URLs are accepted.
2. **Approve** the URL. The app warns if the scheme is not `https`, or if the scheme or host is not
   lowercase. It never changes the URL. (Some Android cameras show a QR code with an uppercase
   `HTTPS://` scheme as plain text.)
3. **Check** the URL. The app requests it and follows redirects. A 2xx response passes. If the check
   fails, you can retry, rescan, or continue anyway.
4. **Tap a tag.** One NFC session does the rest:
   - checks that the tag supports NDEF, is not locked, and is big enough
   - writes the URL as an NDEF URI record (skipped if the tag already holds it)
   - reads the tag back and compares it with the approved URL
   - locks the tag, if "Lock after verified write" is on (it is on by default)
   - checks that the tag now reports read-only

**Locking is permanent.** If a lock fails, tap the same tag again. The app skips the write and locks it.

## Requirements

- An iPhone 7 or newer for NFC. QR scanning needs an A12 chip or newer. iOS 17 or newer.
- A paid Apple Developer team. The NFC Tag Reading capability is not available to free teams.
- Xcode 16 or newer and [XcodeGen](https://github.com/yonaskolb/XcodeGen).
- NFC and the camera do not work in the Simulator. Run on a real device.

## Build

```bash
brew install xcodegen
echo "DEVELOPMENT_TEAM = YOUR_TEAM_ID" > Config/Local.xcconfig
xcodegen
open TagSmith.xcodeproj
```

`project.yml` is the source of truth for the Xcode project, `Info.plist` and the NFC entitlement.
The generated files are not committed. Change the bundle identifier in `project.yml` if it clashes
with your own.

Run the unit tests (URL validation and NDEF payload encoding) with:

```bash
xcodebuild -project TagSmith.xcodeproj -scheme TagSmith \
  -destination 'platform=iOS Simulator,name=iPhone 17' test
```

The camera, URL check and NFC code need a device and are not covered by unit tests.

## Licence

MIT. See [LICENSE](LICENSE).
