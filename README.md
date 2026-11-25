# PigFarm iOS

An independent native iOS livestock management prototype. Not affiliated with LUNGA or Phema Agri. All sample records are fictional. No proprietary assets, Android source code, credentials or backend endpoints are included.

## Demo scope

| Module | Available locally |
| --- | --- |
| Home | Farm summary, herd metrics, quick actions, recent health activity |
| Records | Search/filter, animal registration, origin and family details |
| Health | Vaccinations, medication, deworming, health checks and timeline |
| Reproduction | Heat detection, pregnancy checks, insemination, farrowing and weaning records |
| Farms | Create/edit farm profiles, create rooms, browse farm and room inventory |
| Movement | Assign animals during registration or record dated farm/room movements with history |
| Statistics | Per-farm registered animals, sex distribution, room assignment and activity counts |
| Storage | Local JSON, legacy record decoding, atomic writes |

## Run

- Xcode 16.2+, iOS 17+, no external dependencies.
- Open `PigFarm.xcodeproj`, choose the PigFarm scheme and an iPhone simulator, and run.
- Physical devices require your own signing team.
- Run `swift test` in the repository root to execute the pure Swift domain tests. Swift 6 tools are required; the application uses Swift 5 language mode.
- CI is intentionally deferred for the prototype. No simulator runtime result is asserted without an actual run.

## Demo walkthrough

1. Open Home and browse sample animals and recent health activities.
2. Open Farms, add a fictional farm and create a room.
3. Register a pig and assign it to a farm/room; locate it via Records.
4. Record a vaccination, medication, deworming or health observation.
5. For a female animal, open Reproduction and enter a sample history.
6. Record a move to another farm or room. Verify movement history and statistics.
7. Relaunch the app to confirm local persistence.

## Design and evidence

The application independently adapts publicly described livestock workflows and inspected Android resource layouts. Farm management references include `fragment_addfarm.xml`, `fragment_addfarm_finish.xml`, `fragment_farm_details.xml`, `fragment_farm_rooms_records.xml`, `item_room_record.xml`, `fragment_record_animal_movement.xml`, and `fragment_farm_reports.xml`. Free text fields, default farm migration, room creation, cross-farm moves, and chronological validation are prototype decisions; original server-side rules are not verified.

Statistics reflect the currently assigned animals and their stored histories, not historical farm attribution. Financial figures, animal mortality, sales status, and reproductive outcomes are not inferred from incomplete data. No veterinary or reproductive recommendations are provided.

## Not implemented

Backend authentication/synchronization, marketplace, financial reports, PDF/email delivery, QR codes, real push notifications, farm logos, batch operations, production security review, original dropdown values, automated reproduction schedules and full Android feature parity.

## Release checklist

- [ ] Run the domain regression suite on the target Swift toolchain.
- [ ] Compile and run in an iOS 17+ simulator using Xcode 16.2.
- [ ] Verify registration, farm editing, room creation, moves, health/reproduction records and persistence after relaunch.
- [ ] Check light/dark mode, larger Dynamic Type and VoiceOver on the principal screens.
- [ ] Capture actual simulator screenshots and a short demo video.
- [ ] Confirm permission and remove any private data before sharing the repository.

Version 0.2.0 is the prototype release candidate. A release tag should be created only after validation; this project is not a production-ready port.
