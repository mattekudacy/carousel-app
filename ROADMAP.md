# Roadmap

Based on the January 2027 audit of the code, the open issues and the app's screenshots.

**Goal:** an offline alarm that reliably wakes you before your EDSA Carousel stop.
**Not a goal:** live bus tracking or trip planning. Other apps do that.

Android only until v2. Findings below come from reading the code and replaying simulated rides; the alarm problems still need confirming on a phone.

## Phase 0: Build and test setup

- [x] GitHub Actions runs the tests and builds an installable APK
- [x] Ride-replay tests for every destination in both directions
- [x] "Simulate ride" mode in test builds, to test the alarm with the screen locked

## Phase 1: Make the alarm work (v1.1)

- [x] Trigger alerts from the location stream, not from the tracking screen, which stops updating when the screen is off
- [x] Ask for notification permission on Android 13+
- [ ] Use a real alarm: looping sound, vibration, dismiss button, full-screen alert (#7, one sound first)
- [ ] Correct station coordinates, with separate positions per direction where needed (#1). Arrival is never detected for:
  - Northbound: Tramo, Kamuning, Monumento
  - Southbound: Kamuning, Ayala, PITX
- [x] Reset the inferred direction between trips, so a return trip isn't tracked the wrong way
- [x] Make the system back button show the stop dialog
- [ ] Wake the rider if GPS is lost, plus a backup timer (reworked #4)

**Done when:** every ride-replay test passes with none skipped, and the alarm fires on a locked phone on several real commutes.

## Phase 2: UI overhaul (v1.2)

Design for someone tired, standing in a bus, using one hand.

Problems before the redesign:

- The tracking screen repeats the same facts in several cards, and they can disagree: in the screenshots the next stop is both Monumento and Balintawak
- Status chips squeeze the title down to "Tr..." and are hard to read on purple
- The alert setting covers much of the station list
- Most station rows repeat their name ("Kaingin", "Kaingin Station")
- Hardcoded greys and whites bypass the theme, which risks poor contrast in dark mode
- Some text is 11 px or smaller, and there are no screen-reader labels

Plan:

- [ ] **Agree on the design first:** mock up the four screens below before changing code
- [ ] **Home:** one-tap saved trips (Home, Work) and recent destinations, with direction and station on one screen. Done except recent destinations
- [ ] **Ready to sleep:** check alarm volume, permissions, battery settings and GPS, with a test alarm button. Notification and location checks are done, on the home screen
- [x] **Tracking:** one large answer (stops left and ETA), one route line, one status message; move speed and technical info to a debug screen
- [ ] **Alarm:** full screen, readable half-asleep, large dismiss button
- [x] One source of truth for current and next station
- [ ] New visual identity and app icon, replacing the DOTr logo, which suggests official affiliation
- [x] All colours from the theme, checked in light and dark
- [x] Larger text and touch targets, and screen-reader labels
- [ ] Text moved to translation files, ready for Tagalog

**Done when:** a saved trip starts in one tap, and every screen works in dark mode and at large text size.

## Phase 3: Everyday features (v1.3)

- [x] Remember the alert threshold
- [ ] "Missed your stop" alert
- [ ] Auto-stop on arrival (#5, without waiting for #3)
- [ ] Live progress on the lock screen
- [ ] Tagalog (#6)
- [ ] More alarm sounds and a custom sound (rest of #7)
- [ ] Add Cubao, Magallanes and PITX busway stations once confirmed open

## Phase 4: Release

- [ ] Update Riverpod, Geolocator and the notifications package, one at a time
- [ ] Release signing key, kept separate from the test key
- [ ] Remove unused permissions and check Google Play's rules on alarms and background location
- [ ] Connect or delete the unused off-route and wrong-direction checks
- [ ] Measure battery use on a full ride

## Later

- Trip history (#3)
- Fare reminder (#2), as a small tip rather than a dialog
- iOS (v2): needs location permission text, background mode and a Mac to build
