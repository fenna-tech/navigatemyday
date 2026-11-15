# Groups: questions and bridge answers

Server contract: `docs/integrations/fenna-api-structure.md` (`as:N`). Mismatch table: `docs/integrations/nmd-backend.md` section 11. Q numbers continue the table in `docs/design/groups/spec.md` section 7.

## Q10. Can a viewer see the invite/join code? Is the role bound to the code or chosen by the joiner (`asViewer`)?

**Bridge:** No, and the joiner chooses.
- Only the owner receives `joinCode`: "`joinCode` on a group object is only included when `role` is `owner`" (`as:178`); the join answer for an editor has no `joinCode` (`as:248-252`). Editors and viewers never get it, so `SharedGroup.joinCode` is `''` for them (`lib/data/groups/models/group_models.dart:128-129`).
- The role is chosen by the joiner: `asViewer` is an optional body field, default `false` = joins as `editor`, `true` = `viewer` (`as:241`). The client always sends it (`lib/data/groups/nmd_groups_repository.dart:97`). The code carries no role, the owner cannot issue a viewer-only code, and no endpoint changes a role afterwards (`as:42-60`). Anyone with the code can join as editor.
- Effect on the design: the accepted decision "Invite tab for all roles" (spec Decisions log) cannot be built as written; non-owners would see an empty code and the link `navigatemyday://join/` (`lib/features/groups/widgets/group_invite_members_sheet.dart:105,118,417`). The owner can rotate the code (`PATCH` with `rotateCode`, owner only, `as:289-305`).
- PRODUCT DECISION (see Q23): options are (a) show the Invite tab and code only to owners (matches the server; recommended); (b) show non-owners an "Ask the owner for the code" state with no code or link.

## Q18. Group and member name length limits, join code validity errors

**Bridge:** The server limits (all counted after trimming):
- Group name 1-120 (`as:201,305`). Place name 1-120, address 1-400 (`as:480-481`). Event title 1-120, address 1-400 (`as:579-580`).
- Join code 4-20 characters, normalized to uppercase alphanumeric (`as:240`); generated codes are 6 characters (`as:133`). The join UI accepts 4-12 (spec G-R9 area); no conflict, the UI is stricter.
- Member display name = `deviceName`, 1-60 (`as:85`). `idToken` 20-8000. Day sheet `eventIds` max 200 (`as:680`).
- The repository enforces none of these (`lib/data/groups/nmd_groups_repository.dart`); over-length input returns `400 bad_request`. The form should cap input at these lengths (trim, non-empty, max length) instead of "only trim and non-empty" as spec Q18 assumed.
- Join code validity errors: the server doc does not say which status an invalid, rotated or blocked code returns (`as:222` says join is "blocked" for a revoked device or account). The client maps 400/403/404/409/410 to distinct `AppFailure` kinds (`lib/data/groups/groups_error_mapper.dart:91-117`). PRODUCT DECISION: copy per kind once the backend owner confirms the status (see nmd-backend.md section 9). Until then use one message "That code did not work" for `notFound`, `gone`, `forbidden`, `conflict`, `badRequest` on join.

## Q21. How are event times without an offset handled; what does the server expect and return?

**Bridge:** The server requires an ISO 8601 datetime **with offset** on create and update (`as:574-575,581`) and returns UTC with milliseconds and `Z` (`as:593-594`). The doc does not say what happens to an offset-less string; it falls outside the documented format, expect `400 bad_request`, not a silent UTC read.
- New client: always sends UTC with `Z` (`lib/data/groups/models/group_models.dart:88`; `nmd_groups_repository.dart:496-497,520-521`) and reads an offset-less string as UTC (`group_models.dart:69-85`), which is safe because the server always sends `Z`.
- Old client: sent `DateTime.toIso8601String()`, which has no offset for local times (`docs/integrations/nmd-backend.md` section 5 row 15); it would have been rejected. It was never constructed in `lib/`, so no live behavior changed.
- Not settled by the server: all-day and multi-day events (one start/end instant, no all-day flag, no timezone field), and which calendar day a day sheet `YYYY-MM-DD` refers to (no timezone, `as:662`). PRODUCT DECISION: (a) all-day = local midnight-to-midnight converted to UTC at creation, shown by device-local day (viewers in other timezones will see a shifted day); (b) no all-day events in Groups for now. Also `endsAt` must not be before `startsAt` (`as:559`): the form must validate or the user gets a generic `400`.

## Q22. What `deviceName` does create/join send? (new)

**Bridge:** The server requires either `deviceName` (1-60) or a verified `provider`+`idToken` on create and join (`as:76-87,202,242`). The client sends neither (`nmd_groups_repository.dart:83,97`), so create and join will fail with `400` (nmd-backend.md section 11 row 1). The code does not settle the source of the name; `deviceName` is what the owner sees in the members list (`as:380,387`).
PRODUCT DECISION: (a) the user's display name from Settings if one exists (check `SettingsController`), else the device model; (b) ask once at first create/join with a prefilled default, editable later via `PATCH /members/me` (`as:402-436`, already in the repository as `updateMyMember`); (c) verified Google/Microsoft identity (needs sign-in; out of M3). Recommendation: (b) with a prefilled device name.

## Q23. Invite tab for non-owners (new, from Q10)

**Bridge:** The Decisions log accepted "Invite tab for all roles until the backend owner answers Q10". The answer is in: non-owners have no code. PRODUCT DECISION: confirm option (a) from Q10 (owner-only Invite tab) so spec G-R11/G-R29 can be updated and the tab hidden for editors and viewers.

## Q24. Member count and members list for non-owners (new)

**Bridge:** The group object has no member count (`as:130-135`); `GET /groups/:id/members` is owner only (`as:365`) and returns `403` otherwise. The client defaults `memberCount` to 1 (`group_models.dart:132`) and the spec opens the Members sheet for every role (G-R31). PRODUCT DECISION: (a) hide member count everywhere except for owners (count from the members list), Members sheet owner-only; (b) ask the backend owner to add `memberCount` to the group object and a read-only members list for all roles (`NEEDS API CHANGE`, our backend). Recommendation: (a) now, (b) if designs need the count.
