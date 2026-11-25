# Changelog

## 1.1.0 — visual parity candidate

- Screenshot-led dashboard, onboarding, recent farm activity timeline, animal profile, marketplace and checkout redesign.
- Reference colors, shared rounded cards and actions, four native tabs and feature navigation.
- Optional local import of 13 reference assets from an authorized APK/XAPK, with native fallbacks.
- Existing farm operations, local listing states and simulated checkout preserved; no backend or domain schema changes.
- Asset importer verified against the supplied XAPK (two PNGs, eleven SVGs); simulator compilation, screenshot comparison, accessibility and full regression tests pending. CI remains disabled.

## 1.0.0 — release candidate

### Fixed
- Reject duplicate animal record UUIDs and consistently validate parent tags during registration and profile edits.
- Camera QR scans immediately resolve the local identifier; editing the identifier clears the previous lookup.
- Preserve JSON schema, existing animal histories and the feature freeze.

### Verification
- 76 defined XCTest cases, including seven new identity validation/integration cases.
- Eight isolated tests passed on Linux Swift 6.2.1 (four identity validation and four storage tests); exact tested source and test blobs verified against the repository.
- Remaining 68 tests, full package compilation, Xcode build, simulator walkthrough, and device-dependent checks are pending. CI remains deferred.

## 0.9.0
- Feature-based SwiftUI files, domain model groups, isolated atomic JSON storage, adaptive colors, common Kiswahili controls and accessibility refinements.

## 0.8.0
- Livestock procedure and feeding records, farm reminders and optional local notifications. Feature freeze.

## 0.7.0
- Local demo session, onboarding, editable profile and partial English/Kiswahili localization.

## 0.6.0
- Local animal listings, sample product catalog, cart and simulated orders.

## 0.5.0
- Farm purchases and expenses, date-range financial summaries and PDF export.

## 0.4.0
- Local animal QR identity, sales and death records, archived histories and farm reports.

## 0.3.0
- Profile editing, dated weight records and charts, farm filtering.

## 0.2.0
- Multiple farms, rooms, animal assignments, movement history and farm statistics.

## Initial prototype
- Dashboard, herd records, vaccination, medication, deworming, health checks and reproduction.
