# Release verification — 1.0.0 candidate

This independent native iOS prototype has reached its planned feature freeze. It is not a production port, and no release tag should be published until the required checks pass.

## 1. Reproducible local checks

Use macOS with Xcode 16.2 or a compatible later version. No third-party dependencies or GitHub Actions workflow are required. From the repository root:

```sh
xcodebuild -version
swift --version
swift test
xcodebuild -project PigFarm.xcodeproj -scheme PigFarm \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build
```

Run on an available iOS 17+ simulator from Xcode. The unsigned generic simulator build checks native compilation, not runtime behavior.

## 2. Validation evidence at PR creation

| Check | Result |
| --- | --- |
| Test inventory | 76 XCTest methods across 14 test files |
| Isolated identity helper tests | 4 passed on Linux Swift 6.2.1 |
| Isolated JSON storage tests | 4 passed on Linux Swift 6.2.1 |
| Tested source and test blob hashes | Matched GitHub |
| Xcode/SPM source membership | Static cross-check: 25 Swift files, 10 package sources and 15 app-only exclusions |
| Full package tests and integration tests | Pending; private repository unavailable for direct local checkout in this environment |
| Xcode compilation | Pending |
| Runtime, camera, notifications, PDF export | Pending |

The isolated package contains only the two tested components and their tests. Its results must not be interpreted as a successful build of the whole application.

## 3. Manual acceptance checklist

- [ ] Fresh launch, onboarding, profile changes, language selection and relaunch.
- [ ] Add a farm and room; register an animal, filter by farm/status, edit profile, move animal and record weights.
- [ ] Reject duplicate tags, duplicate record identities and invalid parent tags; check no data loss after validation errors.
- [ ] Record vaccination, medication, deworming, health check, reproduction and procedure observations.
- [ ] Generate QR, manually paste it, scan on supported hardware; handle unknown or invalid codes and denied permission.
- [ ] Record a sale or death; verify history remains read-only, occupancy and sales reports update, and listings become unavailable.
- [ ] Record purchase and expense; check date boundaries and totals; inspect empty, single-page and multipage PDF exports.
- [ ] Create and remove a local listing, place a simulated order, verify stock and confirm farm finances do not change.
- [ ] Schedule, complete and remove reminders; test denied permission, notification delivery and cancellation on a device.
- [ ] Verify existing JSON data remains readable and corrupt storage is protected from overwrite.
- [ ] Inspect light/dark mode, large Dynamic Type and VoiceOver. Review Kiswahili copy with a fluent speaker.
- [ ] Capture screenshots/video of actual simulator output using fictional records.

## 4. Release gate

Do not mark any pending check as passed without executing it. A successful demo release requires a passing full test suite, successful Xcode build and the applicable manual acceptance checks. Document any intentionally excluded hardware feature or unresolved defect. Keep the repository private unless explicitly approved for sharing; do not publish credentials, real farm records, APK assets or backend details.

The prototype uses local session simulation rather than authentication, partial localization, local JSON persistence, and fictional marketplace orders. It has no production backend, audited accounting or verified Android feature parity.
