# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Added

- Shared groups sync with the server when you open Groups or pull to refresh, and restore your groups after a reinstall (iOS).
- Group tokens and the device ID are stored in the iOS Keychain / Android Keystore and excluded from Android backup.
- Deleting an event asks for confirmation.

### Changed

- Shared groups no longer show a built-in sample group outside the demo build.
- Group errors show short, friendly messages instead of raw error text.
- The group Day sheet is removed.
- Only group owners see the Invite and Members sheet and the member count; editors and viewers can leave a group from its page.
- Groups buttons and fields are at least 48 dp, with screen-reader labels.
- Group event times show in your local time, grouped by day.
- Events tab no longer shows built-in sample events outside the demo build.
- Events now shows only your primary and extra calendars.
- Multi-day and all-day events appear on every day they cover.
- Travel-time estimates are hidden until real estimates are available.
- Event dates refresh after midnight and when you return to the app.
- Events asks for calendar access with a full-screen prompt instead of a banner.
- Cancel in the event time pickers now discards changes.
- All-day events are edited with date-only pickers.
- The end date of an all-day event in the editor now shows the last day it covers.
