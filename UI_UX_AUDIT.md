# UI / UX Audit — স্মার্ট দোকানদার

Date: 2 December 2026. Reference: the design screens in `smartdekandar-screen/`
and their `DESIGN.md` (green #059669, amber, red, Hind Siliguri, 48 px touch
targets, card-based layout).

## Overall

The app follows the reference design's colours, type, card layout and
five-tab navigation. Duplicate and overlapping reference screens were merged at
planning time (for example, customers and suppliers share one set of screens).
This audit did not redesign anything; it fixed places where the built screens
broke or drifted.

## Issues found and fixed

### Layout

| Issue | Where | Fix |
|---|---|---|
| Rows overflowed on a 320 px wide phone or with long names and large amounts | Transaction rows, stock rows, customer/supplier rows, product detail (header and stock history), home header, report top row, alerts, cart cards, transaction detail | Amounts now scale down inside a fixed-width trailing area; names wrap or shorten with "…" |
| Title row overflowed in the app bar | New sale | Title and memo-number chip now share the space |
| Status chip could push the name off the row | Customer, supplier and product pickers | Chip width capped |
| Label/value pairs were not right-aligned | All detail cards | Values now sit on the right edge consistently |
| Menu-row trailing text could crowd the title | More menu | Trailing text capped and scaled |

### Colour and contrast

| Issue | Fix |
|---|---|
| Amber text on pale amber was hard to read (below 4.5:1) | Amber text darkened to #B45309 |
| Green figures on pale green were below 4.5:1 | Figures use the darker brand green #047857 |

### Language

| Issue | Fix |
|---|---|
| System-supplied words (date picker, "Back", "Close", copy/paste menu) appeared in English | Bangla localisation switched on for built-in widgets |
| Unknown link showed a raw framework error page | Bangla "page not found" screen with a way home |

### Interaction and feedback

| Issue | Fix |
|---|---|
| Tapping Save twice quickly could create two records | Save buttons ignore further taps while working (customer, supplier, product, stock, expense, staff, cash reconcile, login, OTP) |
| "Add sample data" could be applied twice | Guarded; button shows it is already added |
| Phone rotation produced an untested landscape layout | Locked to portrait, as in the reference |
| With a PIN set, the app stayed open after being left in the background | Asks for the PIN again after one minute away |
| A damaged saved file led to a blank start with no explanation | The file is kept aside and the start screen explains what happened |

### Accessibility

| Issue | Fix |
|---|---|
| Icon-only buttons had no spoken label | Tooltips/labels added (quantity +/−, close, filter, reminder, add stock) |
| Logo had no description | Semantic label added |

### Branding

| Issue | Fix |
|---|---|
| Default Flutter launcher icon | Shop mark from the logo, including Android adaptive icon and iOS icon set |
| Blank white screen while starting | Logo shown on white during start-up |
| iOS name showed "Smartdokandar App" | Now "স্মার্ট দোকানদার" |

## Consistency check

| Area | Result |
|---|---|
| Colours | One palette in `lib/app/theme.dart`; no stray colour values in screens |
| Typography | Hind Siliguri bundled in four weights; shared text styles |
| Spacing | 16 px page padding, 8/12 px gaps, shared card and list widgets |
| Buttons | 48 px minimum height; filled for the main action, outlined for the second, red outline for destructive |
| Numbers | Bangla digits with lakh grouping everywhere; taka sign in front |
| Empty states | Every list has one, with an action where one makes sense |
| Confirmation | Delete, logout, erase-all and leaving an unsaved sale all ask first |
| Feedback | Snack bar after every save; inline messages for validation |

## Second pass

| Issue | Fix |
|---|---|
| White text on the main green button was about 3.8:1 | Buttons, links and selected states use the darker brand green #047857 (5.5:1). The lighter green stays for the dashboard banner, fills and borders |
| Section headings on the More screen sat close to the card above | Top spacing doubled for all section headings |
| Report header overflowed at 2× text size | Header wraps onto two lines |
| Receipt had no print or PDF option | Print and PDF buttons under the receipt |
| Backup screen could only say there is no backup | Save backup file / Restore from backup file, with the date of the last backup shown |
| Staff screen said permissions do not work | Each person can get a PIN; the screen explains how to hand the phone over and warns when the owner PIN is off |
| A staff member had no way to tell why a page was missing | "No permission" page with a way back; the More menu says who is signed in |
| Refusal and not-found pages showed a "+" on the button | Back and home icons |

## Deliberate differences from the reference screens

- No WhatsApp login button (there is no service behind it).
- The OTP screen states that the code is a demo code, until the backend exists.
- Backup is a file the user saves, not a cloud sync status.

These keep the app from showing a control that does nothing.

## Remaining

- No dark theme and no landscape layout; the references define neither.
- A staff member still sees buttons on the home screen for work they may not
  do; tapping one leads to the "no permission" page instead of the form.
- Screen reader behaviour was not tested by ear.
