# Fenna API Structure

Base URLs:
- `/api/*` (primary Next.js App Router mount via `src/app/api/[[...route]]/route.ts`)
- `/*` (root alias for legacy `api.fenna.tech` calls)

CORS allows `Content-Type`, `Authorization`, `X-Device-Id`, and `Idempotency-Key` headers.

---

## General Endpoints (Shared / Non-NMD)

### `GET /api` (or `GET /`)
Returns API metadata and available product namespaces.

**Response (`200 OK`)**
```json
{
  "name": "fenna-api",
  "products": ["nmd"]
}
```

### `GET /api/health` (or `GET /health`)
Checks database connectivity (`SELECT 1`).

**Response (`200 OK`)**
```json
{
  "ok": true
}
```

---

## NavigateMyDay (`nmd`) Endpoints — NMD Only

All 17 endpoints below are mounted under `/api/nmd` (and aliased at `/nmd`) and are accessible exclusively to NavigateMyDay (`nmd`) clients.

### Summary of NMD-Only Endpoints

| Method | Path | Auth / Min Role | Purpose |
| :--- | :--- | :--- | :--- |
| `POST` | `/api/nmd/sync` | `X-Device-Id` + `tokens` map | Incremental & snapshot sync across groups |
| `POST` | `/api/nmd/groups` | `X-Device-Id` + identity | Create a new group (caller becomes `owner`) |
| `POST` | `/api/nmd/groups/join` | `X-Device-Id` + identity | Join a group by join code (`editor` or `viewer`) |
| `POST` | `/api/nmd/groups/restore` | `X-Device-Id` | Re-issue fresh tokens for all active memberships on this device |
| `PATCH` | `/api/nmd/groups/:id` | Bearer (`owner`) | Rename group or rotate join code |
| `DELETE` | `/api/nmd/groups/:id` | Bearer (`owner`) | Soft-delete a group |
| `DELETE` | `/api/nmd/groups/:id/members/me` | Bearer (`viewer` / `editor`) | Leave a group (owners cannot leave) |
| `GET` | `/api/nmd/groups/:id/members` | Bearer (`owner`) | List active members in a group |
| `PATCH` | `/api/nmd/groups/:id/members/me` | Bearer (`viewer`+) | Update caller's device name or verified account |
| `DELETE` | `/api/nmd/groups/:id/members/:memberId` | Bearer (`owner`) | Remove & revoke another member's device |
| `POST` | `/api/nmd/groups/:id/places` | Bearer (`editor`+) | Create a saved place (server-geocoded) |
| `PATCH` | `/api/nmd/groups/:id/places/:placeId` | Bearer (`editor`+) | Update a saved place |
| `DELETE` | `/api/nmd/groups/:id/places/:placeId` | Bearer (`editor`+) | Soft-delete a saved place |
| `POST` | `/api/nmd/groups/:id/events` | Bearer (`editor`+) | Create an event (server-geocoded) |
| `PATCH` | `/api/nmd/groups/:id/events/:eventId` | Bearer (`editor`+) | Update an event |
| `DELETE` | `/api/nmd/groups/:id/events/:eventId` | Bearer (`editor`+) | Soft-delete an event |
| `PUT` | `/api/nmd/groups/:id/daysheet/:date` | Bearer (`editor`+) | Upsert ordered event IDs for a `YYYY-MM-DD` date |

---

### Common Headers & Conventions

#### Required on all `/api/nmd/*` requests
- `X-Device-Id`: `string` (trimmed, 8–128 characters). Identifies the app installation.

#### Optional on non-`GET` `/api/nmd/*` requests
- `Idempotency-Key`: `string`. Replays the stored response (for non-5xx responses) when the same `deviceId` + `key` is retried.
- `Content-Type: application/json` (required for endpoints with a JSON body).

#### Required on group-scoped endpoints (`/api/nmd/groups/:id*`)
- `Authorization: Bearer <token>` — group-specific membership token issued by `create`, `join`, or `restore`.

#### Identity Fields (used by `POST /groups`, `POST /groups/join`, `PATCH /groups/:id/members/me`)
Either a verified account (`idToken` + `provider`) or a `deviceName` must be supplied:
```json
{
  "deviceName": "Alex's iPhone",
  "provider": "google",
  "idToken": "eyJhbGciOiJSUzI1NiIsImtpZCI6Ij..."
}
```
- `deviceName` *(optional, string, trimmed 1–60 chars)*
- `provider` *(optional, `"google" | "microsoft"`, required when `idToken` is provided)*
- `idToken` *(optional, string, 20–8000 chars)*

#### Standard Error Response
```json
{
  "error": "Group token is invalid or expired.",
  "code": "unauthorized"
}
```
Possible `code` values: `bad_request` (`400`), `unauthorized` (`401`), `forbidden` (`403`), `not_found` (`404`), `conflict` (`409`), `gone` (`410`), `server` (`500`).

---

### 1. Sync

#### `POST /api/nmd/sync`
Fetches full snapshots for newly joined/updated groups and paged deltas (up to 500 rows per table) for existing groups since `cursor`.

**Headers**
```http
X-Device-Id: 9f3c2e10-7b4a-4d8a-9c12-1a2b3c4d5e6f
Content-Type: application/json
```

**Request Body**
```json
{
  "cursor": "MTQy",
  "tokens": {
    "a1b2c3d4-e5f6-4789-abcd-0123456789ef": "tok_example_group_token_1",
    "f9e8d7c6-b5a4-4321-9876-fedcba987654": "tok_example_group_token_2"
  }
}
```
- `cursor` *(optional, `string | null`)*: Opaque base64url cursor from a previous sync, or `null`/omitted for initial sync.
- `tokens` *(required, `Record<string, string>`)*: Map of `groupId -> bearerToken` (max 100 groups).

**Response (`200 OK`)**
```json
{
  "cursor": "MTU4",
  "groups": [
    {
      "id": "a1b2c3d4-e5f6-4789-abcd-0123456789ef",
      "name": "Family Trip",
      "role": "owner",
      "joinCode": "K7M4P9",
      "updatedAt": "2026-11-15T09:00:00.000Z"
    }
  ],
  "places": [
    {
      "id": "11111111-2222-4333-8444-555555555555",
      "groupId": "a1b2c3d4-e5f6-4789-abcd-0123456789ef",
      "name": "Union Station",
      "address": "50 Massachusetts Ave NE, Washington, DC 20002",
      "lat": 38.897096,
      "lng": -77.006332,
      "updatedAt": "2026-11-15T09:01:12.000Z"
    }
  ],
  "events": [
    {
      "id": "66666666-7777-4888-8999-aaaaaaaaaaaa",
      "groupId": "a1b2c3d4-e5f6-4789-abcd-0123456789ef",
      "title": "Morning Train",
      "address": "50 Massachusetts Ave NE, Washington, DC 20002",
      "lat": 38.897096,
      "lng": -77.006332,
      "startsAt": "2026-11-16T13:30:00.000Z",
      "endsAt": "2026-11-16T15:00:00.000Z",
      "updatedAt": "2026-11-15T09:02:00.000Z"
    }
  ],
  "daySheets": [
    {
      "groupId": "a1b2c3d4-e5f6-4789-abcd-0123456789ef",
      "date": "2026-11-16",
      "eventIds": ["66666666-7777-4888-8999-aaaaaaaaaaaa"],
      "updatedAt": "2026-11-15T09:03:00.000Z"
    }
  ],
  "deleted": {
    "groups": [],
    "places": ["bbbbbbbb-cccc-4ddd-8eee-ffffffffffff"],
    "events": []
  },
  "revoked": ["f9e8d7c6-b5a4-4321-9876-fedcba987654"],
  "hasMore": false
}
```
> Note: `joinCode` on a group object is only included when `role` is `"owner"`.

---

### 2. Groups

#### `POST /api/nmd/groups`
Creates a new group and assigns the caller as `owner`.

**Headers**
```http
X-Device-Id: 9f3c2e10-7b4a-4d8a-9c12-1a2b3c4d5e6f
Idempotency-Key: 3a7f1c2e-8b90-4d12-9abc-def012345678
Content-Type: application/json
```

**Request Body**
```json
{
  "name": "Family Trip",
  "deviceName": "Alex's iPhone"
}
```
- `name` *(required, string, trimmed 1–120 chars)*
- Plus identity fields (`deviceName` and/or `provider` + `idToken`).

**Response (`201 Created`)**
```json
{
  "group": {
    "id": "a1b2c3d4-e5f6-4789-abcd-0123456789ef",
    "name": "Family Trip",
    "role": "owner",
    "joinCode": "K7M4P9",
    "updatedAt": "2026-11-15T09:00:00.000Z"
  },
  "token": "r9Kp2vX8mQ4nL7wZ1cB5yH3jD6fT0sA_eG2uN4iM8oP",
  "changeSeq": "101"
}
```

---

#### `POST /api/nmd/groups/join`
Joins an existing group using its join code. Blocked if the device or verified account was previously revoked.

**Headers**
```http
X-Device-Id: 1c2d3e4f-5a6b-4789-8abc-def012345678
Content-Type: application/json
```

**Request Body**
```json
{
  "code": "K7M4P9",
  "asViewer": false,
  "provider": "google",
  "idToken": "eyJhbGciOiJSUzI1NiIsImtpZCI6Ij...",
  "deviceName": "Sam's iPad"
}
```
- `code` *(required, string, 4–20 chars; normalized uppercase alphanumeric)*
- `asViewer` *(optional, boolean, defaults to `false` -> joins as `"editor"`)*
- Plus identity fields (`deviceName` and/or `provider` + `idToken`).

**Response (`200 OK`)**
```json
{
  "group": {
    "id": "a1b2c3d4-e5f6-4789-abcd-0123456789ef",
    "name": "Family Trip",
    "role": "editor",
    "updatedAt": "2026-11-15T09:00:00.000Z"
  },
  "token": "x4Mn7pQ2wR9tY5uI1oP3aS6dF8gH0jK_lZ2xC4vB6nM",
  "changeSeq": "105"
}
```

---

#### `POST /api/nmd/groups/restore`
Issues fresh bearer tokens for every active (non-deleted) group membership associated with `X-Device-Id`. No request body is required.

**Headers**
```http
X-Device-Id: 9f3c2e10-7b4a-4d8a-9c12-1a2b3c4d5e6f
```

**Response (`200 OK`)**
```json
{
  "memberships": [
    {
      "group": {
        "id": "a1b2c3d4-e5f6-4789-abcd-0123456789ef",
        "name": "Family Trip",
        "role": "owner",
        "joinCode": "K7M4P9",
        "updatedAt": "2026-11-15T09:00:00.000Z"
      },
      "token": "z8Xc5vB2nM9mK4jH7gF1dS3aP6oI0uY_tR2eW4qA6sD"
    }
  ]
}
```

---

#### `PATCH /api/nmd/groups/:id`
Updates a group's name and/or rotates its join code. **Owner only.**

**Headers**
```http
X-Device-Id: 9f3c2e10-7b4a-4d8a-9c12-1a2b3c4d5e6f
Authorization: Bearer <owner_token>
Content-Type: application/json
```

**Request Body**
```json
{
  "name": "Summer Road Trip",
  "rotateCode": true
}
```
- `name` *(optional, string, trimmed 1–120 chars)*
- `rotateCode` *(optional, boolean)*

**Response (`200 OK`)**
```json
{
  "group": {
    "id": "a1b2c3d4-e5f6-4789-abcd-0123456789ef",
    "name": "Summer Road Trip",
    "role": "owner",
    "joinCode": "W3Q8R2",
    "updatedAt": "2026-11-15T09:15:00.000Z"
  },
  "changeSeq": "112"
}
```

---

#### `DELETE /api/nmd/groups/:id`
Soft-deletes a group. **Owner only.**

**Headers**
```http
X-Device-Id: 9f3c2e10-7b4a-4d8a-9c12-1a2b3c4d5e6f
Authorization: Bearer <owner_token>
```

**Response (`200 OK`)**
```json
{
  "ok": true,
  "changeSeq": "120"
}
```

---

#### `DELETE /api/nmd/groups/:id/members/me`
Removes the caller from the group. **Editors and viewers only** (`409 conflict` if caller is `owner`).

**Headers**
```http
X-Device-Id: 1c2d3e4f-5a6b-4789-8abc-def012345678
Authorization: Bearer <member_token>
```

**Response (`200 OK`)**
```json
{
  "ok": true,
  "changeSeq": "121"
}
```

---

### 3. Members

#### `GET /api/nmd/groups/:id/members`
Lists all active members in the group. **Owner only.**

**Headers**
```http
X-Device-Id: 9f3c2e10-7b4a-4d8a-9c12-1a2b3c4d5e6f
Authorization: Bearer <owner_token>
```

**Response (`200 OK`)**
```json
{
  "members": [
    {
      "memberId": "44444444-5555-4666-8777-888888888888",
      "role": "owner",
      "name": "Alex's iPhone",
      "account": null,
      "joinedAt": "2026-11-15T09:00:00.000Z",
      "isYou": true
    },
    {
      "memberId": "99999999-aaaa-4bbb-8ccc-dddddddddddd",
      "role": "editor",
      "name": "Sam's iPad",
      "account": {
        "provider": "google",
        "email": "sam@example.com"
      },
      "joinedAt": "2026-11-15T09:05:00.000Z",
      "isYou": false
    }
  ]
}
```

---

#### `PATCH /api/nmd/groups/:id/members/me`
Updates the caller's device name or attaches a verified Google/Microsoft account. **Any group member.**

**Headers**
```http
X-Device-Id: 1c2d3e4f-5a6b-4789-8abc-def012345678
Authorization: Bearer <member_token>
Content-Type: application/json
```

**Request Body**
```json
{
  "deviceName": "Sam's iPhone 16",
  "provider": "microsoft",
  "idToken": "eyJ0eXAiOiJKV1QiLCJhbGciOiJSUzI1NiJ9..."
}
```

**Response (`200 OK`)**
```json
{
  "member": {
    "memberId": "99999999-aaaa-4bbb-8ccc-dddddddddddd",
    "role": "editor",
    "name": "Sam's iPhone 16",
    "account": {
      "provider": "microsoft",
      "email": "sam@example.com"
    },
    "joinedAt": "2026-11-15T09:05:00.000Z",
    "isYou": true
  }
}
```

---

#### `DELETE /api/nmd/groups/:id/members/:memberId`
Removes and permanently revokes another member's device (and verified account, if attached) from the group. **Owner only.** (`409 conflict` if targeting own device.)

**Headers**
```http
X-Device-Id: 9f3c2e10-7b4a-4d8a-9c12-1a2b3c4d5e6f
Authorization: Bearer <owner_token>
```

**Response (`200 OK`)**
```json
{
  "ok": true,
  "changeSeq": "125"
}
```

---

### 4. Places

#### `POST /api/nmd/groups/:id/places`
Creates a saved place and geocodes `address` server-side (`lat`/`lng` are `null` if geocoding is unavailable). **Editor or owner.**

**Headers**
```http
X-Device-Id: 9f3c2e10-7b4a-4d8a-9c12-1a2b3c4d5e6f
Authorization: Bearer <editor_or_owner_token>
Content-Type: application/json
```

**Request Body**
```json
{
  "id": "11111111-2222-4333-8444-555555555555",
  "name": "Union Station",
  "address": "50 Massachusetts Ave NE, Washington, DC 20002"
}
```
- `id` *(optional, UUID)*
- `name` *(required, string, trimmed 1–120 chars)*
- `address` *(required, string, trimmed 1–400 chars)*

**Response (`201 Created`)**
```json
{
  "place": {
    "id": "11111111-2222-4333-8444-555555555555",
    "groupId": "a1b2c3d4-e5f6-4789-abcd-0123456789ef",
    "name": "Union Station",
    "address": "50 Massachusetts Ave NE, Washington, DC 20002",
    "lat": 38.897096,
    "lng": -77.006332,
    "updatedAt": "2026-11-15T09:01:12.000Z"
  },
  "changeSeq": "102"
}
```

---

#### `PATCH /api/nmd/groups/:id/places/:placeId`
Updates a place's `name` and/or `address` (re-geocoding if `address` is provided). **Editor or owner.**

**Headers**
```http
X-Device-Id: 9f3c2e10-7b4a-4d8a-9c12-1a2b3c4d5e6f
Authorization: Bearer <editor_or_owner_token>
Content-Type: application/json
```

**Request Body**
```json
{
  "name": "Washington Union Station",
  "address": "50 Massachusetts Ave NE, Washington, DC 20002"
}
```

**Response (`200 OK`)**
```json
{
  "place": {
    "id": "11111111-2222-4333-8444-555555555555",
    "groupId": "a1b2c3d4-e5f6-4789-abcd-0123456789ef",
    "name": "Washington Union Station",
    "address": "50 Massachusetts Ave NE, Washington, DC 20002",
    "lat": 38.897096,
    "lng": -77.006332,
    "updatedAt": "2026-11-15T09:20:00.000Z"
  },
  "changeSeq": "130"
}
```

---

#### `DELETE /api/nmd/groups/:id/places/:placeId`
Soft-deletes a place. **Editor or owner.**

**Headers**
```http
X-Device-Id: 9f3c2e10-7b4a-4d8a-9c12-1a2b3c4d5e6f
Authorization: Bearer <editor_or_owner_token>
```

**Response (`200 OK`)**
```json
{
  "ok": true,
  "changeSeq": "131"
}
```

---

### 5. Events

#### `POST /api/nmd/groups/:id/events`
Creates a scheduled event and geocodes `address` server-side. `endsAt` must not be before `startsAt`. **Editor or owner.**

**Headers**
```http
X-Device-Id: 9f3c2e10-7b4a-4d8a-9c12-1a2b3c4d5e6f
Authorization: Bearer <editor_or_owner_token>
Content-Type: application/json
```

**Request Body**
```json
{
  "id": "66666666-7777-4888-8999-aaaaaaaaaaaa",
  "title": "Morning Train",
  "address": "50 Massachusetts Ave NE, Washington, DC 20002",
  "startsAt": "2026-11-16T13:30:00Z",
  "endsAt": "2026-11-16T15:00:00Z"
}
```
- `id` *(optional, UUID)*
- `title` *(required, string, trimmed 1–120 chars)*
- `address` *(required, string, trimmed 1–400 chars)*
- `startsAt`, `endsAt` *(required, ISO 8601 datetime with offset)*

**Response (`201 Created`)**
```json
{
  "event": {
    "id": "66666666-7777-4888-8999-aaaaaaaaaaaa",
    "groupId": "a1b2c3d4-e5f6-4789-abcd-0123456789ef",
    "title": "Morning Train",
    "address": "50 Massachusetts Ave NE, Washington, DC 20002",
    "lat": 38.897096,
    "lng": -77.006332,
    "startsAt": "2026-11-16T13:30:00.000Z",
    "endsAt": "2026-11-16T15:00:00.000Z",
    "updatedAt": "2026-11-15T09:02:00.000Z"
  },
  "changeSeq": "103"
}
```

---

#### `PATCH /api/nmd/groups/:id/events/:eventId`
Updates any subset of `title`, `address`, `startsAt`, `endsAt`. **Editor or owner.**

**Headers**
```http
X-Device-Id: 9f3c2e10-7b4a-4d8a-9c12-1a2b3c4d5e6f
Authorization: Bearer <editor_or_owner_token>
Content-Type: application/json
```

**Request Body**
```json
{
  "title": "Express Morning Train",
  "endsAt": "2026-11-16T15:30:00Z"
}
```

**Response (`200 OK`)**
```json
{
  "event": {
    "id": "66666666-7777-4888-8999-aaaaaaaaaaaa",
    "groupId": "a1b2c3d4-e5f6-4789-abcd-0123456789ef",
    "title": "Express Morning Train",
    "address": "50 Massachusetts Ave NE, Washington, DC 20002",
    "lat": 38.897096,
    "lng": -77.006332,
    "startsAt": "2026-11-16T13:30:00.000Z",
    "endsAt": "2026-11-16T15:30:00.000Z",
    "updatedAt": "2026-11-15T09:25:00.000Z"
  },
  "changeSeq": "140"
}
```

---

#### `DELETE /api/nmd/groups/:id/events/:eventId`
Soft-deletes an event. **Editor or owner.**

**Headers**
```http
X-Device-Id: 9f3c2e10-7b4a-4d8a-9c12-1a2b3c4d5e6f
Authorization: Bearer <editor_or_owner_token>
```

**Response (`200 OK`)**
```json
{
  "ok": true,
  "changeSeq": "141"
}
```

---

### 6. Day Sheet

#### `PUT /api/nmd/groups/:id/daysheet/:date`
Creates or replaces the ordered list of event IDs for a given date (`YYYY-MM-DD`). Duplicate IDs are deduplicated; all IDs must belong to the group and not be deleted. **Editor or owner.**

**Headers**
```http
X-Device-Id: 9f3c2e10-7b4a-4d8a-9c12-1a2b3c4d5e6f
Authorization: Bearer <editor_or_owner_token>
Content-Type: application/json
```

**Request Body**
```json
{
  "eventIds": [
    "66666666-7777-4888-8999-aaaaaaaaaaaa"
  ]
}
```
- `eventIds` *(required, `string[]`, max 200 items)*

**Response (`200 OK`)**
```json
{
  "daySheet": {
    "groupId": "a1b2c3d4-e5f6-4789-abcd-0123456789ef",
    "date": "2026-11-16",
    "eventIds": [
      "66666666-7777-4888-8999-aaaaaaaaaaaa"
    ],
    "updatedAt": "2026-11-15T09:03:00.000Z"
  },
  "changeSeq": "104"
}
```
