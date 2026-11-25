# PigFarm iOS

Independent native iOS livestock record management prototype. Not affiliated with LUNGA or Phema Agri. All farm and animal records are fictional. No proprietary assets, code, credentials, or backend endpoints included.

## Demo flow

1. Open Farm overview to see herd totals.
2. Register a pig with a unique tag, breed, sex, birth date and weight. Optionally add source, family tags and initial health observations.
3. Find the animal in Records by tag, breed or source, and filter by recorded vaccinations.
4. Open its profile and record a sample vaccination.
5. Return to Home and observe updated counts. Restart the app to check persistence.

## Run

- Xcode 16.2 or later; iOS 17+ simulator. Open `PigFarm.xcodeproj`, select the PigFarm scheme and an iPhone simulator, then Run. No dependency downloads required.
- Physical device requires your own signing team.
- `swift test` in the repository root runs the pure Swift domain tests (not the app scheme). The project uses Swift 5 language mode with the Xcode 16.2 compiler; the test package uses Swift 6.

## Scope and limitations

- Native SwiftUI navigation, editable mock data, local JSON persistence, validation and domain tests.
- Scope informed by the uploaded Android package layout names for dashboard, farm animal records, animal registration and vaccination. Screen design and field behavior are independent choices, not verified Android parity.
- No real backend, authentication, notifications, sync, commerce, analytics, clinical recommendations, or production data handling. iPad layout and simulator runtime require validation on macOS.
- No official branding or third-party assets. Do not describe this as a finished or authorized LUNGA port.

Registration sections are inspired by the Android layout names for basic, source, family and health information. Specific fields and filter behavior are independent demo design decisions, not verified Android business rules. Existing local records remain readable when optional fields are absent.

## Dashboard and animal profile

The native dashboard includes a farm header, herd overview, farm activities and recent recorded vaccinations. The profile presents pig ID, breed, gender, weight, birth date and calculated age. These choices are informed by the Android dashboard and specific-animal layouts; the demo does not implement its report, investment, QR, room or parity functions. No official graphics or runtime visual parity are claimed.

## Vaccination records

The single-animal vaccination form includes the fields recovered from `fragment_record_vaccination.xml` and `item_vaccination_record.xml`: animal ID, vaccine type, administered date, drug expiry, quantity (ml), withdrawal days, reason, vet name, phone and cost (TZS). Extra fields are optional for compatibility with existing records; validation is independent of the unverified Android business rules. This prototype records user-provided values and provides no dosage or withdrawal guidance. Batch recording, editing/deletion and backend integration are not implemented.

## Medication tracking

Open an animal profile and select Record medication. The form and history include drug used, disease type, date of diagnosis, treatment duration, expiry, quantity, withdrawal days, and vet contact details. The fields are based on the APK's `fragment_record_medication.xml` and `item_medication_record.xml`; free-text disease entry, optional fields, and validation are independent prototype decisions. The original disease picker values and backend rules are not verified. Records are stored locally and old JSON remains decodable. This is a record-keeping demo, not medical advice. No batch recording, editing, deletion or server integration.

## Deworming, health checks and activity history

Record deworming date and drug from an animal profile, with its latest recorded deworming date. Health checks capture date, symptoms, optional temperature (°C) and comments. The source layouts are `fragment_record_deworming.xml`, `item_dewormed_record.xml`, `fragment_farm_health_check.xml`, `item_health_record.xml` and `fragment_animal_diagnosis.xml`. Diagnosis is represented as recorded health observations and existing medication history, not a diagnostic algorithm. The unified timeline combines all four record types on Home and Health. Next-deworming calculations, disease classification, batch operations and server-side rules are excluded because their behavior is unverified. Validation and field optionality are independent demo decisions.

## Reproduction management

Open Reproduction from Home or a female animal's profile. The prototype records heat detection, pregnancy checks, insemination, farrowing and weaning, with a filterable per-animal history. Fields are informed by the uploaded Android layouts: `fragment_record_heat_detection.xml`, `fragment_record_heat_check.xml`, `fragment_record_insemination.xml`, `fragment_record_farrowing.xml` and `fragment_record_weaning.xml`.

Pregnancy and heat results use explicit yes/no selections; insemination and breed values use free text because the original dropdown options are unverified. Female-only eligibility, date restrictions, positive litter rules and optional source/weight data are independent demo validation decisions. No reproductive predictions, automatic piglet registration, parity calculation, batch processing or enforced reproductive state transitions. Existing records remain decodable. The app does not provide veterinary recommendations.

## Continuous integration

The CI workflow runs on pull requests and pushes to `main`, with manual dispatch available. It pins Xcode 16.2 on `macos-15`, runs `swift test`, and compiles the native app for a generic iOS simulator without signing. It does not install, launch or exercise the app in a simulator.

Run the equivalent checks locally:

```sh
swift test
xcodebuild -project PigFarm.xcodeproj -scheme PigFarm -configuration Debug -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

Before a demo release, confirm both CI checks pass and manually exercise registration, health records, reproduction records, persistence after relaunch, and navigation on an iPhone simulator. No App Store submission is implied.
