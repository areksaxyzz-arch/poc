# mapbox-maps-ios attribution remote PoC

This PoC is built to prove one narrow claim:

`mapbox-maps-ios` opens arbitrary non-`http(s)` attribution URLs when they arrive from remote, attacker-controlled attribution metadata and the app uses the default attribution opener.

This bundle gives you:

- `AttributionRemotePoC`: a small UIKit app that uses `MapView(frame:mapInitOptions:)` with no custom `AttributionURLOpener`
- `PocMapboxHelper`: a helper app that registers `pocmapbox://`
- `remote/osm-malicious.tilejson`: attacker-controlled remote TileJSON with a `pocmapbox://...` attribution link
- `remote/osm-benign.tilejson`: control sample with a normal `https://...` attribution link
- `REPORT_TEMPLATE.md`: a report skeleton with the right framing

## Why this PoC is the right shape

It avoids the weak version of this finding.

- The malicious attribution is not hardcoded into app logic.
- The source metadata is meant to come from a remote TileJSON document over HTTPS.
- The iOS app uses the SDK's default opener path.
- The helper app gives you clean proof of cross-app invocation without abusing `tel:` or `sms:`.

## Build

1. Host the files in [remote](/home/nobcoder/mapbox/poc/mapbox-maps-ios-attribution-poc/remote) on an HTTPS origin you control.
2. Keep the JSON body unchanged unless you need to adjust the helper scheme payload.
3. Generate the Xcode project:

```sh
cd /home/nobcoder/mapbox/poc/mapbox-maps-ios-attribution-poc
xcodegen generate
```

4. Open the generated project in Xcode.
5. Set a valid Mapbox test token in [Info.plist](/home/nobcoder/mapbox/poc/mapbox-maps-ios-attribution-poc/Sources/AttributionRemotePoC/Info.plist:1) under `MBXAccessToken`.
6. Build and install both apps on the same iOS simulator or device.

## No iOS hardware path

If you do not own a Mac or iPhone, use a GitHub repository that is kept private and run the included workflow:

1. Make sure the repository is private before pushing any PoC material.
2. Add a repository secret named `MAPBOX_ACCESS_TOKEN`.
3. Trigger [.github/workflows/ios-attribution-poc.yml](/home/nobcoder/mapbox/.github/workflows/ios-attribution-poc.yml:1).
4. The workflow will:
   - generate the Xcode project
   - boot an iOS simulator on a macOS runner
   - serve the malicious TileJSON locally to the simulator
   - install the helper app
   - run an XCUITest that taps the attribution path
   - save an `.xcresult` bundle and simulator video as artifacts

This CI run is good for runtime proof and smoke validation.
For the final HackerOne submission, a real HTTPS-hosted remote TileJSON video is still stronger than a localhost-backed simulator run.

## Capture flow

1. Start `PocMapboxHelper` once so the custom scheme handler is installed.
2. Launch `AttributionRemotePoC`.
3. Paste your hosted malicious TileJSON URL into the URL field.
4. Tap `Load remote TileJSON`.
5. Keep the overlay visible in the video. It shows:
   - the exact remote URL
   - the fetched HTTP status
   - the raw remote response body
   - the parsed `attribution` value
6. After the raster layer loads, tap the attribution info button on the map.
7. Tap the attribution item with the title `OpenStreetMap`.
8. `PocMapboxHelper` should open and display `pocmapbox://opened?proof=mapbox-ios`.
9. Repeat with the same malicious attribution value on Android. Expected there: nothing launches because Android already rejects non-`http(s)` attribution schemes.

## Hosting notes

- Use a real HTTPS URL for the final video and report.
- Do not use a localhost URL as your primary evidence.
- If you need a quick smoke test first, localhost is fine, but it is weaker than a real remote host.

## Strong evidence checklist

- Record the hosted TileJSON URL before launching the iOS app.
- Show the iOS app fetching the remote JSON and parsing the malicious attribution.
- Show that the app code uses the default `MapView` initializer and does not install a custom opener.
- Show the tap path from attribution menu to helper app launch.
- Show the same payload on Android failing because of the scheme allowlist.

## Limits

This bundle was created in a Linux workspace. I could not run `xcodegen`, `xcodebuild`, or the iOS apps here, so you still need to validate the generated project on macOS before submitting anything.
