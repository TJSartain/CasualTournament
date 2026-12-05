# Changelog

All notable changes to this project are documented here.

## 2.1.0

Double elimination in the Bracket Draw demo.

- The demo now plays out a full double-elimination draw: tapping a
  competitor decides their match and drops the loser into a losers
  bracket, built from the same `BracketCompetitor`/`BracketStyle` field as
  the winners bracket.
- Added a small finals bracket (grand final plus a conditional,
  dashed-until-required bracket-reset game) that determines the overall
  champion per standard double-elimination rules.
- The controls overlay gained a Winners/Losers/Finals picker to switch
  between the three brackets, all sharing the same look, geometry, and
  tap-to-decide behavior.
- Fixed every bracket drawing's connector lines so corners render as one
  continuous line instead of a piecewise, notched join.

## 2.0.0

Full rewrite to SwiftUI + SwiftData + MVVM+, per `CLAUDE.md`.

- Replaced the UIKit/Storyboard app (AppDelegate, view controllers, custom
  UIKit bracket views) with a SwiftUI app and an `AppCoordinator`-driven
  `NavigationStack`.
- Replaced the Core Data stack with SwiftData models (`Tournament`, `Team`,
  `Game`).
- Ported the double-elimination bracket engine (seeding, result propagation,
  bye auto-advance, grand final / bracket-reset logic) into a stateless,
  unit-tested `TournamentService` — no more global mutable state.
- Ported the hand-built bracket frame-layout math into pure, unit-tested
  layout structs, rendered with SwiftUI `Canvas` and positioned views.
- Removed unused extensions, named colors, and image assets left over from
  earlier iterations of the app.
- Raised the deployment target to iOS 17 and the language mode to Swift 6.
- Team cap: 5–16 teams (was 5–32; the legacy bracket-wiring tables never
  actually supported more than 16, so 17–32 teams crashed before this
  release).

## 1.0 and earlier

Original UIKit/Core Data implementation. See git history prior to the
2.0.0 rewrite for details.
