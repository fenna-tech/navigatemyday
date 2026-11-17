# Vendor logos

Access date for all sources below: 2026-11-17.

## Microsoft: USED

- Guideline page: https://learn.microsoft.com/en-us/entra/identity-platform/howto-add-branding-in-apps ("Sign in with Microsoft: Branding guidelines for applications")
- File: https://learn.microsoft.com/en-us/entra/identity-platform/media/howto-add-branding-in-apps/ms-symbollockup_mssymbol_19.svg
- Fetched via MicrosoftDocs/entra-docs at commit 01f21c9cc0b62201307d84ae8b9d42a28b6d1f49, because the build proxy blocks learn.microsoft.com. Same image as the guideline page.
- Files: `microsoft_logo.svg` (official, unchanged), `microsoft_logo.png` (21 px), `2.0x/microsoft_logo.png` (42 px), `3.0x/microsoft_logo.png` (63 px).
- Terms quoted:
  - "use the Microsoft logo to convey that Microsoft manages these accounts"
  - "To download the official Microsoft logo for use in your app, right-click the one you want to use and then save it"
  - "DON'T alter the Microsoft logo."
  - "DON'T expose end users to the Azure or Active Directory brands."
- Decision: used. Place it next to Microsoft account wording.
- The PNGs are an exact integer-scale rendering (21/42/63 px) of the official SVG's four squares, drawn with ImageMagick `-draw` on a transparent background. Never recolor or reshape them.

## Google: NOT ADDED (open item)

- Guidelines: https://developers.google.com/identity/branding-guidelines (updated 2026-07-07)
- Asset bundle: https://developers.google.com/static/identity/images/signin-assets.zip
- Not downloaded: the build environment's proxy blocks developers.google.com.
- Terms quoted:
  - "Do: Use the Google 'G' by itself for action button if needed."
  - "Don't: Use the Google icon or logo by itself without the button boundary and without text to indicate the user action."
  - "you can't change the size or color of the Google 'G' logo. It must be the standard color version … and appear on a white background"
  - "Use of Google brands in ways not expressly covered by this document is not allowed without prior written consent from Google."
- Decision: a bare G as a radio-row icon is not expressly covered. Use the G only inside a sign-in action (bounded, with action text such as "Continue with Google", on white), taken unmodified from the bundle. The Calendars row keeps its current icon until Marcus decides.

## Apple: NOT ALLOWED

- https://www.apple.com/legal/intellectual-property/guidelinesfor3rdparties.html: "You may not use the Apple Logo or any other Apple-owned graphic symbol, logo, or icon … for any other purpose except pursuant to an express written trademark license from Apple." Word marks are allowed only "in a referential phrase".
- Sign in with Apple HIG (https://developer.apple.com/design/human-interface-guidelines/sign-in-with-apple) offers the logo only for Sign in with Apple buttons. The app uses EventKit, not Sign in with Apple.
- App Store Marketing Guidelines (https://developer.apple.com/app-store/marketing/guidelines/): "Don't use the standalone Apple logo."
- The Apple Calendar app icon is also an Apple-owned icon.
- Decision: the Apple row keeps a generic (non-Apple) calendar glyph and the word "Apple".

## How to use

```dart
Image.asset('assets/branding/logos/microsoft_logo.png')
```

Flutter picks the resolution-aware variants (`2.0x/`, `3.0x/`) automatically. R9 onboarding reuses these assets.
