# Microsoft integration (project-specific)

No secrets in this file. Client IDs and tenant IDs are fine to record here.

## Package choices
- Auth: <!-- msal_auth / flutter_appauth, version -->
- Graph: REST via dio

## Registration per flavor
| Flavor | Bundle ID / package | Client ID | Authority (common / organizations / consumers / tenant) | iOS redirect | Android redirects (debug / upload / Play hash) |
|---|---|---|---|---|---|
| dev | | | | | |
| beta | | | | | |
| prod | | | | | |

## Account types supported
<!-- work/school, personal, both -->

## Scopes in use
| Scope | Admin consent? | Personal accounts supported? | Requested where | Why |
|---|---|---|---|---|
| User.Read offline_access | no | yes | sign-in | identity + refresh |

## Graph endpoints called
| Endpoint | $select | Paging / delta | Notes |
|---|---|---|---|

## Known quirks
-
