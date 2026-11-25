# PigFarm iOS

Independent native iOS livestock record management prototype. Not affiliated with LUNGA or Phema Agri. All farm and animal records are fictional. No proprietary assets, code, credentials, or backend endpoints included.

## Demo flow

1. Open Farm overview to see herd totals.
2. Register a pig with a unique tag, breed, sex, birth date and weight.
3. Find the animal in Records using its tag.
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
