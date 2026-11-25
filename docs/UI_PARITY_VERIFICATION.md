# Visual acceptance — v1.1.0

1. Import authorized assets with the README command, build on Xcode 16.2, and run the app on a comparable iPhone simulator. A clean checkout also needs a successful build with no imported images.
2. Compare all six references at equivalent viewport widths: green header and activity tiles; onboarding illustration and yellow Next; marketplace Sell/Buy, transaction card, listing thumbnail and filters; rounded checkout with quantity controls and yellow CTA; dated activity rows/filter; pig banner, summary card and history tabs.
3. Verify four tabs, Home access to farms/market/animal registration/health, and all previous record actions via Manage. Confirm checkout is simulated and listing status is local.
4. Verify light/dark mode, large Dynamic Type, VoiceOver, local language selection, empty states, archive states, long names and safe-area behavior.
5. Run `swift test` and perform the existing release verification walkthrough. No Xcode or simulator result is claimed here.

Known differences: native iOS navigation/tab bar, typography, device dimensions and controls; original vector paths are converted to SVG and tinted; no live approval/payment/investment behavior. Additional screens without reference screenshots use a shared theme rather than asserted one-to-one layouts.
