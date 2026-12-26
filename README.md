# ha_hud

A macOS menu bar app for switching Home Assistant devices on and off.

## Build and install

Needs macOS 15 or later and Xcode.

    ./scripts/build-app.sh --install

## Set up

1. Click the house icon in the menu bar, then **Settings**.
2. Enter your Home Assistant address and a long-lived access token
   (Home Assistant: your profile, Security, Long-lived access tokens).
3. Tick the devices you want in the menu.
4. To have it come back after a restart, tick **Start ha_hud at login**.
   Use the copy in /Applications for this.

The token is stored in the macOS keychain. The app is signed ad hoc, so
after a rebuild macOS may ask to let it read the token again. Choose
**Always Allow**.

## What it controls

Lights, switches, fans, humidifiers, sirens and input booleans. Climate,
covers, locks and media players need more than on/off and are not listed yet.

## Develop

    swift test
    swift scripts/make-icon.swift   # after changing the icon

`HA_HUD_URL` and `HA_HUD_TOKEN` override the saved connection, for running
against a fake server.

- `Sources/HAHudCore`: the REST client and models, covered by tests.
- `Sources/HAHud`: the SwiftUI app.
