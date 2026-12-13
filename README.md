# Bluetooth Configurator - A KOReader plugin for Android to configure page turners


> [!IMPORTANT]
> This plugin is **Android only.** Have a Kobo? Try [this](https://github.com/onatbas/bluetooth.koplugin) plugin instead. Kindle? Try [this](https://gist.github.com/liquidguru/1e9c77f9389cdf23f94d2a94b220c90a).

Bluetooth Configurator is a KOReader plugin that lets you easily and intuitively map Bluetooth game controller, page turner, and hardware keyboard buttons to actions within the reader and file manager. Not only is this far easier than the official way of using [keymapping](https://github.com/koreader/koreader/wiki/Android-tips-and-tricks#customize-keys), but it provides more controls than keymapping allows. It supports standard media keys, hardware keyboards, and D-pad/joystick controllers. Several page turners can share one set of bindings, and a controller in keyboard mode never gets in the way of typing on a real keyboard.

<img src="demo.gif" height="400" />
<img height="400" alt="File manager bindings" src="https://github.com/user-attachments/assets/acf1948d-787d-4c68-bdb3-8037c6e6397e" />

<img height="400" alt="Reader bindings" src="https://github.com/user-attachments/assets/48182716-fa1f-4e11-8129-5cad2847a415" />

<img height="400" alt="Choose action" src="https://github.com/user-attachments/assets/d7e19e4c-82b7-4840-be4e-59f25cc7ac68" />

<img height="400" alt="Common actions" src="https://github.com/user-attachments/assets/06fb398d-e151-4c60-b1d8-01fd66b4064b" />

<img height="400" alt="Actions search" src="https://github.com/user-attachments/assets/50268a43-eb1d-46e4-89c3-84e005f33518" />

<img height="400" alt="Press a button" src="https://github.com/user-attachments/assets/0be03810-e824-472a-98f3-f5f57e20c677" />




## Requirements

- KOReader on **Android** (not supported on Kindle, Kobo, or other platforms)
- A Bluetooth page turner, controller, or device with a hardware keyboard

## Installation

1. Download or clone this repository
2. Copy the `bluetoothconfigurator.koplugin` folder into your KOReader `plugins` directory
3. Restart KOReader
4. Open **Plugins → Bluetooth Configurator** from either the file manager or the reader

## Usage

Bluetooth Configurator keeps separate bindings for the reader and the file manager. Open **Plugins → Bluetooth Configurator** from the area you want to configure:

- Open it from the file manager to edit **File Manager** bindings
- Open it while reading a book to edit **Reader** bindings

- Tap **Add Binding** to create a new binding
- Tap **"tap to set..."**. The plugin will begin listening for your controller, page turner, or keyboard.
- Press the desired button you want to pair. The plugin captures the button and notes which kind of device it came from (see [Multiple Devices and Keyboards](#multiple-devices-and-keyboards)).
- Select **Single Click**, **Long Press**, or **Double Click**, then choose the action to trigger. Repeat for any other gestures you want to use.
- Use the 🗑 icon to remove a binding

Bindings are saved automatically and persist across sessions. The same physical button can be bound to different actions in the reader and file manager.

## Button gestures

Each button has one row. Tap its action summary to edit the three gestures independently. The summary shows the single-click action and a count of additional gestures, such as **Next Page +2**. If single click is empty, the first configured gesture is shown instead. Tap the button name to record a different button. The trash icon removes all three gestures for the row.

For example, assign **Next Page** to Single Click, **Next Chapter** to Long Press, and **Toggle Bookmark** to Double Click.

| Configured gestures | When a single click fires |
| --- | --- |
| Single Click only | Immediately on press, with the original repeat behavior |
| Single Click and Long Press | Immediately on release for a short press |
| Single Click and Double Click, with or without Long Press | After the double-click interval expires following release |

A long press fires once when the hold threshold is reached. A double click fires on the second release if the second press started before the interval expired. Neither gesture also fires a single click. If you click once and then hold the second press through the long-press threshold, the first click and the long press both fire. Different buttons and devices have independent timers.

Leave Single Click empty to use just the other gestures. Clearing Double Click restores the timing for that button immediately. Long Press requires the device to report a held button. Some remotes send a brief press and release even when held.

Open **Gesture Timing** to adjust the global thresholds for both Reader and File Manager.

| Setting | Default | Range | Step |
| --- | --- | --- | --- |
| Long Press Duration | 500 ms | 200–1500 ms | 50 ms |
| Double Click Interval | 300 ms | 100–600 ms | 25 ms |

Values entered manually round to the nearest step. **Reset to Defaults** restores both thresholds and keeps your bindings. Existing bindings continue to work as single clicks.

## Supported Actions

Bluetooth Configurator uses KOReader's built-in dispatcher action list, so any action available elsewhere in KOReader (or added by another plugin, e.g. a registered Profile) is available here too, automatically, without needing a plugin update.

The action picker (tap a gesture to open it) is organized as:

- **Clear Selected Action(s)** — clears the selected gesture without closing the picker
- **Nothing** — explicitly binds no action
- **Common Actions** — a curated shortlist of the actions people bind most often for the current context
- **General / Device / Screen and lights / File browser / Reader** — KOReader's own dispatcher categories, covering everything else

Tapping an action **replaces** whatever was previously bound to that gesture. Long-pressing an action **toggles** it in the current set: unselected actions are added, and selected actions are removed. A checkmark shows which action (and which category it's in) is currently bound.

Tap the search icon to filter actions live as you type. Selecting an action from the results works the same as selecting it from a category, and tapping outside the search dialog closes it.

When editing File Manager bindings, reader-only categories like Reader, Paging, Rolling, and Document are hidden from the picker. Reader bindings still show the full reader-focused action set.

## Reader and File Manager Bindings

Bluetooth Configurator keeps separate binding sets for the reader and the file manager, matching KOReader's gesture behavior. Open the plugin from the reader to edit reader bindings, or from the file manager to edit file manager bindings.

If you updated from a version before v2.2.0, your existing bindings were migrated into the **Reader** set automatically, and the new **File Manager** bindings started empty.

Bindings are saved in KOReader's settings folder as `settings/bluetoothconfigurator.lua`. On Android, the full path is usually:

```text
/sdcard/koreader/settings/bluetoothconfigurator.lua
```

To back up or move your Bluetooth Configurator setup, copy that file to your backup location or onto another KOReader device. It contains both the **Reader** and **File Manager** binding sets.

When updating from older versions, Bluetooth Configurator automatically migrates any bindings previously stored in KOReader's global `settings.reader.lua` file into `settings/bluetoothconfigurator.lua`. After that migration, the dedicated `bluetoothconfigurator.lua` file is the one to back up.

## Multiple Devices and Keyboards

When you set up a button, Bluetooth Configurator also notes what kind of device you pressed it on:

- **Page turners and gamepads**: a button set up from one works from all of them, so several page turners can share one set of bindings without setting each one up.
- **Devices that act as a full keyboard** (a real keyboard, or a controller in keyboard mode such as the 8BitDo Micro's K mode): the button only works from that one device. The same key from any other keyboard keeps doing what it normally does, so typing a note on a keyboard is never taken over by a controller binding. Bindings like this show the device's name in the list.

### Upgrading from v2.2.5 or earlier

Bindings set up before v2.2.6 don't record a device, so they keep working from any device, exactly as before. Nothing changes until you set a button up again.

If a controller in keyboard mode is stopping some letters from being typed on a real keyboard, set up each of that controller's buttons again: tap the button in the binding list and press it on the controller. The controller's name then appears next to the button, and the keyboard types those letters normally.

## Updates

Updates can be checked for and installed from within the plugin. Open a book, then go to **Plugins → Bluetooth Configurator**, tap the ⚙ icon in the top right, and select **Check for Updates**. If an update is available, the plugin shows the release notes before installing. After you choose **Update and restart**, KOReader restarts automatically.

The settings panel also includes **Check for updates on wake**, which controls whether the plugin checks for updates when KOReader wakes or resumes.

## Controller Input Diagnostics

When a controller button is not detected:

1. Open **Bluetooth Configurator**.
2. Tap the ⚙ settings icon.
3. Tap the small bug/debug button beside **Back**.
4. Press every controller button that needs to be identified. The full-screen report keeps listening after each event, so several presses and buttons can be recorded in one session.
5. Tap **Copy** and paste the report into a support message, or take a screenshot of the report.

The **Controller / Device** section appears once at the top after the first event. It includes Android's device name and ID, descriptor, vendor and product IDs, supported input sources, keyboard type, and virtual-device status. The **Button / Axis Events** section below it records press and release actions, Android keycodes, raw scan codes, input sources, repeat counts, and all active standard controller axes.

Use **Clear** to discard the current device information and event samples while continuing to listen. Use **Back** to stop listening and return to the plugin settings page, or **Close** (including the title-bar close button) to stop listening and exit the report.

If the report remains on **Waiting for controller input**, Android did not deliver that input to KOReader. This helps distinguish an Android connection or controller-mode problem from an unsupported key or axis mapping in the plugin.

## If Your Controller Is Not Working

1. Confirm the controller is paired in Android's Bluetooth settings and works in another Android app. If it supports several modes, reconnect it in keyboard, media-control, or gamepad mode and try each mode.
2. Restart KOReader after connecting the controller, then try creating a binding again.
3. Open **Bluetooth Configurator → ⚙ → bug/debug button**.
4. Press every affected button several times, including both short presses and holds. If the controller has directional controls, triggers, or a joystick, exercise those too.
5. Tap **Copy**. The copied report includes the controller identity and all captured key and axis events.
6. [Open a GitHub issue](https://github.com/titandrive/bluetoothconfigurator.koplugin/issues/new) and paste the complete report. Also include:
   - Controller brand and model
   - Android reader/phone model and Android version
   - KOReader version and Bluetooth Configurator version
   - The controller connection mode, if it has more than one
   - What each physical button should do
   - Whether the diagnostic screen captured nothing, captured an event that cannot be bound, or captured a binding that does not run

Do not edit keycodes, scan codes, descriptors, or other values in the report. Those exact values are what make it possible to add support for an unfamiliar controller. The report does not include Bluetooth addresses or personal book data.

## Validated Devices
Although this plugin should work with any Android based E-Reader and bluetooth controller, it has been validated with the following devices:

### E-Readers / Android Devices 
- Boox Go 7 (Color / Black & White)
- Boox Nova 2
- BigMe Hibreak Pro
- Minimal Phone
- Samsung S26 Ultra

### Controllers / Page Turners / Keyboards
- 8BitDo Micro (gamepad and keyboard modes)
- 8BitDo FC30
- 8BitDo SN30 Pro
- [Amazon Smart Selfie Ring](https://a.co/d/0aWYZfTW)
- [ADZERD Page Turner Ring](https://a.co/d/09Ze3ATI)

## Testers Needed
As this plugin is in beta, testers are needed and appreciated! If you run into any controllers, hardware keyboards, actions that don't work, or other problems, don't hesitate to create an issue. I am a big proponent of accessibility and want this plugin to work perfectly for everyone. Page turners have been a life saver for me.

## Running the tests

Run both suites from the repository root with LuaJIT. They use a simulated clock, KOReader widgets, and Android input events.

```sh
luajit tests/gestures.lua
luajit tests/android_input.lua
```

For an Android smoke test, assign all three gestures to one button. Check that a short click, a hold, and a double click each trigger only the expected action. Clear Double Click and verify that a short click fires on release. Clear Long Press too and verify that the button fires on press again.

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE) for details.

## AI Disclosure

This plugin was developed with the assistance of [Claude Code](https://claude.ai/code) (Anthropic). All code was reviewed and tested by the author.
