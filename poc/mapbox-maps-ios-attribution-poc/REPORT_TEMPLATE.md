# Report template

## Title

`mapbox-maps-ios` opens arbitrary non-`http(s)` attribution URLs via the default opener

## Summary

`mapbox-maps-ios` opens attribution links without restricting schemes to safe web schemes such as `http` and `https`. When an app uses the default attribution flow and loads attacker-controlled attribution metadata from a remote style/source, tapping the attribution item can trigger arbitrary non-web URL scheme launches on iOS.

I verified this with a remote TileJSON source whose `attribution` field contains:

```html
<a href="pocmapbox://opened?proof=mapbox-ios">OpenStreetMap</a>
```

When the victim app loads that TileJSON through `RasterSource.url`, the attribution item appears in the SDK attribution UI. Tapping it opens the helper app registered for `pocmapbox://...`.

This is a cross-app trust-boundary issue: untrusted remote map metadata reaches a native URL-opening sink in the default SDK behavior.

## Affected component

`mapbox-maps-ios`

## Prerequisites

- The victim app uses `mapbox-maps-ios`.
- The victim app uses the default attribution UI/opener path.
- The victim app loads remotely controlled style/source content or otherwise insufficiently trusted attribution metadata.

## Steps to reproduce

1. Build and install the two PoC apps:
   - `AttributionRemotePoC`
   - `PocMapboxHelper`
2. Host the attached `osm-malicious.tilejson` file on an HTTPS origin.
3. Confirm the hosted TileJSON response contains:

```json
"attribution": "<a href=\"pocmapbox://opened?proof=mapbox-ios\">OpenStreetMap</a>"
```

4. Launch `AttributionRemotePoC`.
5. Paste the hosted malicious TileJSON URL into the app.
6. Tap `Load remote TileJSON`.
7. Confirm the app overlay shows:
   - the exact remote URL
   - HTTP 200
   - the raw response body
   - the parsed malicious attribution value
8. Open the attribution menu in the map UI.
9. Tap the `OpenStreetMap` attribution item.
10. Observe that iOS launches `PocMapboxHelper` and hands it `pocmapbox://opened?proof=mapbox-ios`.

## Observed result

Tapping the attribution item launches the helper app through the non-`http(s)` URL:

`pocmapbox://opened?proof=mapbox-ios`

## Expected result

The default attribution flow should reject or ignore non-web schemes and only allow safe web schemes such as `http` and `https`.

## Impact

Untrusted remote map metadata crosses into native URL opening. A malicious style/source attribution entry can trigger arbitrary deep-link or system-scheme invocation when a user taps an attribution item in an iOS app that uses the default SDK attribution behavior.

This is not framed as RCE or account takeover. The security issue is unsafe external application invocation from untrusted remote attribution content.

## Android parity

The Android implementation already hardens this flow by rejecting non-`http(s)` schemes before launching an intent, so the same payload does not open anything there.

## Relevant code paths

### iOS

- Default `MapView` initializer installs the default opener:
  - [MapView.swift](/home/nobcoder/mapbox/mapbox-maps-ios/Sources/MapboxMaps/Foundation/MapView.swift:324)
- Attribution parser preserves actionable links without scheme filtering:
  - [Attribution.swift](/home/nobcoder/mapbox/mapbox-maps-ios/Sources/MapboxMaps/Style/Attribution.swift:160)
- Attribution menu forwards taps to the opener:
  - [AttributionMenu.swift](/home/nobcoder/mapbox/mapbox-maps-ios/Sources/MapboxMaps/Attribution/AttributionMenu.swift:46)
- Default opener calls `UIApplication.open` without a scheme allowlist:
  - [AttributionURLOpener.swift](/home/nobcoder/mapbox/mapbox-maps-ios/Sources/MapboxMaps/Foundation/AttributionURLOpener.swift:23)
- Remote TileJSON is a supported source input:
  - [RasterSource.swift](/home/nobcoder/mapbox/mapbox-maps-ios/Sources/MapboxMaps/Style/Generated/Sources/RasterSource.swift:10)

### Android

- Non-`http(s)` attribution URLs are rejected before launching:
  - [AttributionDialogManagerImpl.kt](/home/nobcoder/mapbox/mapbox-maps-android/plugin-attribution/src/main/java/com/mapbox/maps/plugin/attribution/AttributionDialogManagerImpl.kt:175)
- Negative test coverage already exists for `tel:` / `sms:` style payloads:
  - [AttributionDialogManagerImplTest.kt](/home/nobcoder/mapbox/mapbox-maps-android/plugin-attribution/src/test/java/com/mapbox/maps/plugin/attribution/AttributionDialogManagerImplTest.kt:229)

## Remediation

- Whitelist `http` and `https` only in the default iOS attribution opener.
- Ignore or drop non-web schemes before they reach `UIApplication.open(...)`.
- Optionally keep a developer opt-in override for apps that explicitly want custom attribution scheme handling.

## Attachments to include

- Video showing:
  - remote malicious TileJSON URL
  - network response in the iOS PoC app
  - attribution menu tap
  - helper app opening
  - Android control case not opening
- The malicious TileJSON file
- The helper app screenshot showing the received `pocmapbox://...` URL
