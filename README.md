# PigFarm iOS

An independent native iOS livestock management prototype. Not affiliated with LUNGA or Phema Agri. All sample records are fictional. No proprietary assets, Android source code, credentials or backend endpoints are included.

## Demo scope

| Module | Available locally |
| --- | --- |
| Onboarding and profile | Local demo session, editable display profile, persisted language preferences |
| Home | Farm summary, herd metrics, quick actions, recent health activity |
| Records | Farm-scoped search/filter, registration, editable breed, origin, family and health notes |
| Identification | Local animal QR generation, camera scanning and paste-based lookup |
| Lifecycle | Sale/death entry, status filtering, preserved read-only historical records |
| Growth | Dated weight measurements, current weight, history and Swift Charts trend |
| Health | Vaccinations, medication, deworming, health checks and timeline |
| Reproduction | Heat detection, pregnancy checks, insemination, farrowing and weaning records |
| Farms | Create/edit farm profiles, create rooms, browse farm and room inventory |
| Movement | Assign animals during registration or record dated farm/room movements with history |
| Statistics | Per-farm active/sold/deceased counts, active room occupancy, gross recorded sales (TZS) and activity counts |
| Finances | Farm purchases, other expenses, period summaries, and multipage PDF export |
| Marketplace | Local animal listings, fictional catalog, cart and simulated order history |
| Livestock procedures | Castration, iron injection, tail procedure, pregnancy loss and feeding records |
| Reminders | Farm-scoped tasks, completion history, optional local notifications |
| Storage | Local JSON, legacy record decoding, atomic writes |

## Run

- Xcode 16.2+, iOS 17+, no external dependencies.
- Open `PigFarm.xcodeproj`, choose the PigFarm scheme and an iPhone simulator, and run.
- Physical devices require your own signing team.
- Run `swift test` in the repository root to execute the pure Swift domain tests. Swift 6 tools are required; the application uses Swift 5 language mode.
- CI is intentionally deferred for the prototype. No simulator runtime result is asserted without an actual run.

## Demo walkthrough

1. Choose English or Kiswahili, follow or skip the introduction, and enter using a fictional display name or the sample profile. Open Home and browse sample animals and recent health activities.
2. Open Farms, add a fictional farm and create a room.
3. Register a pig and assign it to a farm/room; locate it via Records.
4. Record a vaccination, medication, deworming or health observation.
5. For a female animal, open Reproduction and enter a sample history.
6. Record a move to another farm or room. Verify movement history and statistics.
7. Edit the animal profile, record weights on different dates, and inspect the weight chart and history.
8. Filter Records by farm and confirm new registration defaults to the selected farm.
9. Open an animal QR code and paste its identifier into Records > Scan or enter QR. On supported physical devices, scan a QR code displayed on a second device.
10. Record a fictional sale or death; verify archived status, active room occupancy, report counts and history.
11. Open a farm's Purchases and expenses screen; enter fictional costs, choose a financial report period, and export a PDF.
12. Open Market, create a local animal listing, browse the sample catalog, place a simulated order and inspect order history.
13. Open Profile and settings from Home. Change language, edit the demo profile and leave/reenter the session.
14. Record a fictional livestock procedure or feeding observation and create a farm reminder. Mark it complete or remove it; optionally enable local notifications.
15. Relaunch the app to confirm local persistence.

## Design and evidence

The application independently adapts publicly described livestock workflows and inspected Android resource layouts. Farm management references include `fragment_addfarm.xml`, `fragment_addfarm_finish.xml`, `fragment_farm_details.xml`, `fragment_farm_rooms_records.xml`, `item_room_record.xml`, `fragment_record_animal_movement.xml`, and `fragment_farm_reports.xml`. Free text fields, default farm migration, room creation, cross-farm moves, and chronological validation are prototype decisions; original server-side rules are not verified.

Statistics reflect the currently assigned animals and their stored histories, not historical farm attribution. Sale and death counts are based on explicit local disposition records. Recorded purchases and expenses are explicit local entries. Accounting profits, mortality rates and reproductive outcomes are not inferred from incomplete data. No veterinary or reproductive recommendations are provided.

## Profile editing and growth tracking

The source APK includes `fragment_edit_animal_profile.xml`, `fragment_record_weight.xml`, `fragment_weight_profile_records.xml` and `fragment_weight_records.xml`. This release implements an independent native workflow rather than claiming exact original field behavior. Breed, origin, parent tags and health notes can be edited. Identity, sex and birth date are preserved, and weight/location changes use their dedicated record workflows. Parent tags are text references, not validated pedigree relationships.

Weight history stores one positive finite measurement per calendar day, with optional notes. Backfilled measurements are sorted chronologically, and the latest dated measurement sets the displayed weight. Legacy registration weight is preserved until the first dated measurement; its original date is not invented. The chart appears only when at least two measurements exist. Farm filters combine with search and vaccination filters; other tabs remain global.

## Lifecycle, QR identification and reports

The inspected Android resources are `fragment_record_death.xml`, `fragment_record_sales.xml`, `fragment_animal_qr_code.xml`, `fragment_animal_scan_details.xml`, `fragment_q_r_scanner.xml`, and `fragment_farm_reports.xml`. Death records capture type, optional disease and reason. Sale records capture whole TZS amount, reason, optional details and buyer information. The source shows a decimal amount field; the prototype deliberately stores whole shillings without floating-point money arithmetic.

Sold and deceased are mutually exclusive terminal states, with confirmation and read-only history. The disposition date cannot precede the latest recorded event (calendar-day resolution). Room occupancy and dashboard inventory exclude inactive animals; archived profiles retain their last farm and room. Farm totals represent current/last assigned animals, and sales are gross recorded receipts rather than audited accounts. No correction/reversal workflow or calculated mortality percentage.

QR payloads use an independent `pigfarm:v1:<UUID>` format, contain no buyer/owner data and resolve only against the local dataset. Use manual paste on simulators or devices without camera support. Camera scanning uses VisionKit on supported hardware with permission, and needs physical device verification. QR image export and Android QR compatibility are not implemented.

## Farm finances and PDF export

The supplied XAPK contains `fragment_record_purchases.xml`, `fragment_purchases_records.xml`, `fragment_purchases_report_records.xml`, `item_purchases_report_record.xml`, `fragment_farm_reports.xml` and `fragment_sales_report_records.xml`. The purchase form includes the literal label `Cost(Tsh)`. Original financial logic is not verified. The independent demo records purchases and other expenses as mutually exclusive categories using positive whole TZS amounts. Description, supplier and notes are independent prototype fields. Account and phone input fields present in the Android purchase form are deliberately omitted; no payment is processed.

Financial reports show animal sale receipts, purchases, other expenses, total costs and recorded balance for one farm and an inclusive date range. Sales are attributed to the animal's last assigned farm; veterinary costs on health records are not automatically imported. Totals use Decimal, not floating-point money arithmetic. A recorded balance is not accounting profit or a reconciled bank balance. No financial assumptions are inferred from livestock records.

Export PDF uses the native UIGraphicsPDFRenderer and fileExporter, with report totals and paginated transaction rows. The export omits supplier/contact details and notes; long descriptions may be truncated. The user chooses where to save the file. Actual rendering, pagination and Files export require simulator/device verification. The prototype supports entry creation and history but not correction, deletion or payment reconciliation.

## Marketplace simulation

The supplied XAPK was inspected for `fragment_marketplace.xml`, `fragment_product_list.xml`, `fragment_product_buy.xml`, `fragment_record_listing.xml`, `fragment_checkout_page.xml`, `item_product_listing.xml`, and `item_product_on_sale.xml`. The layouts include My listings, List Product, Description, product price/stock, Order Info, Subtotal, VAT, Shipping cost and Place Order. The original checkout also names payment providers. No provider integration is implemented.

This independent local prototype allows one draft listing per active animal, with a whole-TZS asking price and description. Listings are not published, can be removed, and become unavailable when the animal is sold or deceased. Four fictional feed/equipment/supply products form a searchable catalog; stock is simulated and derived from persisted order snapshots. Cart quantities are transient. Orders validate available stock and snapshot unit prices; totals use Decimal. No order changes herd ownership, farm costs, financial reports or real inventory. Shipping, VAT, photos, live listings and payment processing are not simulated.

## Onboarding, local profile and language preferences

The supplied XAPK was reopened and the binary XML string pools inspected for `fragment_login.xml`, `fragment_register.xml`, `fragment_choose_language.xml`, `fragment_onboardingscreen_one.xml`, `fragment_onboardingscreen_two.xml`, `fragment_onboardingscreen_three.xml`, `fragment_profile.xml`, `fragment_profile_info.xml` and `fragment_profile_settings.xml`. Most original text is referenced through compiled resources, not directly present in the inspected pools. The onboarding copy, role field, session behavior and settings are independent prototype decisions, not recovered original authentication logic.

First launch shows a skippable introduction and a local display profile form. Entering the demo persists preferences atomically with existing farm records. Leaving the demo preserves records and allows reentry without replaying onboarding. No password, phone number, email address, token, server request or account verification is used. A local session is a navigation simulation, not authentication or access control; profiles share the installation's farm data. If existing storage cannot be decoded, the app retains its read-only recovery behavior.

English and Kiswahili are supported in the onboarding flow, profile editor, settings, main tab labels and selected dashboard headings/actions. The chosen locale is applied to SwiftUI formatters through the environment. Common form controls, section headings and navigation titles are now also translated. Specialized business fields, dynamic enum labels, catalog data, domain errors and PDF reports remain English. Swahili copy is independently authored and requires native-speaker review before production use.

## Livestock procedures and farm reminders

Inspected binary XML layouts in the supplied XAPK: `fragment_record_castration.xml`, `fragment_record_iron_injection.xml`, `fragment_record_tail_procedure.xml`, `fragment_record_abortion.xml`, `fragment_record_feeds.xml`, `fragment_notifications.xml`, `item_notification.xml` and `fragment_dashboard.xml`. Most field labels are compiled resource references; original field values and scheduling rules were not resolved. The prototype provides independent historical entry fields (date, free-text description and positive finite feed weight for feeding). Castration is restricted to male animals and pregnancy loss to female animals. No veterinary instructions, procedure recommendations, feed calculations or automated treatment schedules are provided. Inactive animals remain read-only.

Farm reminders are user-entered tasks with a farm, title, due date and completion state. The notification feature uses native UserNotifications, requests permission only on explicit user action, and refreshes the next 32 future incomplete reminders across all farms when opening the reminders screen, returning from the add form or changing a reminder. Completion/removal cancels its scheduled request. Alerts use generic text without task details. In-app reminders remain available when permission is denied. Notification delivery and scheduling must be verified on hardware; no server push, recurring schedules, automatic background replenishment or notification deep links are implemented.

## Architecture and interface refinement

Version 0.9.0 separates the former two large Swift files into domain model groups, the Herd aggregate, Foundation-only JSON persistence, a main-actor observable store, reusable UI and feature-specific screens. Both Xcode and Swift Package Manager explicitly list source membership; the domain test package excludes SwiftUI. No business features or persisted field names changed. The storage component distinguishes missing files from read/decoding errors, writes atomically, and encodes before replacing data. FarmStore retains its read-only recovery policy and publishes changes only after a successful write.

Adaptive green foreground colors, a fixed dark dashboard hero, improved icon backgrounds, grouped accessibility labels and selected Dynamic Type refinements are implemented. Common English/Kiswahili controls and headings have expanded coverage. These changes require iOS simulator/device and fluent-speaker review; no accessibility certification or full localization is claimed.

## Reference UI and original artwork (v1.1.0)

The six supplied Android screenshots informed the new dashboard, onboarding, recent activity list, animal profile, marketplace sell/buy and checkout layouts. The design uses the measured screenshot palette, rounded cards, green gradient tiles, yellow actions and four native tabs (Home, Records, Reminders and Profile). Farm management, health and marketplace remain reachable from Home. Other forms keep native SwiftUI controls and receive the shared visual theme.

Original image files are intentionally not checked in. If you have permission to reuse the APK artwork, run the following command **once before building** (Python 3, standard library only):

```sh
python3 scripts/import_reference_assets.py /path/to/Lunga.xapk
```

The script extracts two exact PNGs (pig banner and thumbnail), converts the three onboarding VectorDrawable illustrations to SVG, and converts eight original icon paths to template SVGs for native tinting. It writes 13 image sets into the existing Xcode asset catalog, ignored by Git. No original app code, credentials, provider logos or APK is bundled. Without imported assets, SF Symbols are displayed instead. Exact Nunito font binaries were not found in the supplied APK; native iOS typography is retained. Use only artwork you are authorized to reuse. No pixel-perfect equivalence is claimed until the app is rendered and compared on iOS.

The timeline derives events from recorded dates, not an invented registration date. Seller listing filters use local states rather than simulated approval statuses. Checkout remains explicitly simulated; tax, shipping and actual payment are not introduced. The request-investment link is not reproduced because the prototype does not implement that service. Existing domain logic and saved JSON schema remain unchanged.

## Not implemented

Real authentication, account isolation, full Swahili localization, backend synchronization, live marketplace, full accounting and reconciliation, payment processing, automatic email delivery, Android QR interoperability, QR image export, server push notifications, farm logos, batch operations, production security review, original dropdown values, automated reproduction schedules and full Android feature parity.

## Release checklist

- [ ] Run the domain regression suite on the target Swift toolchain.
- [ ] Compile and run in an iOS 17+ simulator using Xcode 16.2.
- [ ] Verify registration, farm editing, room creation, moves, health/reproduction records, profile edits, weight measurements, farm filtering, QR lookup, sale/death transitions, purchases, other expenses, financial date filters and persistence after relaunch.
- [ ] Verify procedure entries, reminder lifecycle, denied permission, pending notification cancellation and actual notification delivery on a device.
- [ ] Verify first launch, skip, profile editing, leaving/reentering the demo, language switching and preferences after relaunch.
- [ ] Review Swahili copy with a fluent speaker.
- [ ] Verify local listings, status changes, cart quantities, stock limits, simulated orders and history after relaunch.
- [ ] Export and inspect PDFs for empty, single-page and multipage reports.
- [ ] Verify camera authorization, scanning and manual fallback on supported hardware.
- [ ] Check light/dark mode, larger Dynamic Type and VoiceOver on the principal screens.
- [ ] Capture actual simulator screenshots and a short demo video.
- [ ] Confirm permission and remove any private data before sharing the repository.

Version 1.1.0 is the visual-parity prototype release candidate. The version number does not imply verified production readiness. Publish the release tag only after the release checklist passes. See [CHANGELOG.md](CHANGELOG.md) and [Release verification](docs/RELEASE_VERIFICATION.md).
