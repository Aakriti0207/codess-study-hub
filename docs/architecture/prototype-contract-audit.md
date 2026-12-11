# Prototype contract audit

The [Phase 4.2 contract notes](phase-4-2-contracts.md) describe the contribution, profile and AI workflows added after this audit.

[Student Learning Platform OpenAPI v1](../api/student-learning-openapi.yaml) defines the wire contract. The [ERD](ERD.svg) defines entity identity and relationships. The [user workflow](User%20Workflow.png) and [backend architecture](Backend%20Arch%20-%20Codess.svg) provide supporting context. The checked-in API filename is `student-learning-openapi.yaml`. There is no separate `docs/api/openapi.yaml` in this checkout.

## Existing models and repository coverage

| Prototype | Research contract and discrepancy |
| --- | --- |
| `Subject`, `SubjectOffering`, and the institution-to-branch map | A canonical subject has an identity and aliases. An institutional course has its own identity, official name, course code and syllabus version. A programme belongs to an institution, a curriculum belongs to a programme, and a curriculum-course relationship places a course in a semester. The prototype combines these in display rows and uses slugs instead of UUIDs. Existing offering routes are local fixture identifiers. |
| `AcademicRepository` and syllabus strings | The lookup projects course details, browse combines the catalogue hierarchy ending in `GET /curricula/{curriculumId}/courses`, and text search approximates `GET /search`. Current search returns offering matches only. The API returns a paginated union of course and institution results. `GET /courses/{courseId}/syllabus` returns identified, numbered units with descriptions and topics. The prototype renders inline syllabus strings without unit or topic identity. |
| `AcademicResource` and `ResourceRepository` | The notes, PYQ and lab types match. Public reads now filter by both review approval and a separate publication status; moderation writes approved submissions into this same repository. The fixture ties each resource to one offering, while the ERD uses a course-resource join. It also models format separately, unit and topic links by ID, and PYQ metadata by resource and course. The public `Resource` schema requires `format` and `files` and supports `unitIds`, `examYear` and `isSolved`. Fixture unit labels, exam type text and tags do not fulfill those fields. The mock list returns a plain list in place of the API's `ResourcePage` envelope. |
| PDF reader and export | Bundled assets remain the source for fixture resources. Submitted contributions use their actual selected PDF bytes for review and reading while the app process remains alive; the bytes are not persisted. A restart leaves metadata but not the uploaded document, and review explicitly blocks approval when that file is unavailable. The research models resource files with their own IDs and metadata. A backend adapter must resolve `GET /resources/{resourceId}/files/{fileId}/access` for the resource-file pair, returning `FileAccess` with `url` and `expiresAt`. |
| Playlist previews | The previews are UI text fixtures. The planned playlist read returns curated playlists scoped to a course, optionally filtered by unit, with ordered videos. |
| Demo session and contextual assistant | SharedPreferences stores a demo session flag and per-demo-user saved IDs on this device. The specified authentication flow exchanges a Google authorization code with PKCE, rotates refresh tokens and revokes sessions on logout. `GET /me` returns the authenticated profile. The assistant is a presentation stub. Proposed AI jobs require bearer authentication and validated course, file, unit or page context as applicable. |

These repositories project fixture data for the current UI. Their return values are Dart view models and should not be serialized as API responses. Keep stable fixture links and saved IDs when changing the prototype. A later backend adapter will need the original UUIDs, response envelopes and normalized relationships.

## Authentication and moderation

Public catalogue, search, published resource and file reads, curated playlists and resource reporting use the original public operations. Contributions and own-profile reads require a demo student session. The admin route has explicit simulated student, moderator, and administrator roles; repository operations enforce moderator checks for reviews, reports and publication changes, with administrator-only display-tag operations. Approval validates metadata and the in-memory PDF, updates the shared resource repository, and records the review and a single 10-point demo award in the contribution ledger. The API does not specify a point amount, and SharedPreferences does not provide a cross-key database transaction. Catalogue administration remains read-only because the local flattened fixtures cannot safely represent the contract's institution → programme → curriculum → course hierarchy. Nothing in this workspace provides production authentication or a backend.

## Proposed saved-resource extension

Add a user-resource relationship with a unique `(user_id, resource_id)` pair and `created_at`. Foreign keys reference the existing user and resource. All operations below require bearer authentication and derive ownership from the session. The client sends no user ID in the URL or body.

| Operation | Proposed contract |
| --- | --- |
| `GET /me/saved-resources` | Accept `page` and `limit`. Return `200 ResourcePage` with published saved resources ordered by save time descending, using resource ID to break ties. Omit unpublished resources from items and total. |
| `PUT /me/saved-resources/{resourceId}` | No body. Save a published resource by UUID. Return `204` on creation or an existing save, and `404` when the resource is unknown or unpublished. |
| `DELETE /me/saved-resources/{resourceId}` | No body. Return `204` after removal or if the caller has no matching save. Allow removal even after unpublication. |

Use original `Error` responses for invalid input and missing authentication. The mock uses local per-user ID sets, filters reads through publication visibility, and serializes idempotent writes. The saved page resolves IDs through the resource repository. Pagination, UUID validation and session-derived ownership are parts of the proposed wire contract.

## Proposed admin-assigned display tag extension

Add optional, nullable `adminTag` to public `Resource` metadata. Store one optional display label per existing resource. Use existing fields for actual content format and PYQ solved status, even when the display tag repeats them.

Propose `PUT /admin/resources/{resourceId}/tag` with bearer authentication and administrator authorization. Require a JSON object with `adminTag` set to a trimmed string of 1 to 40 characters or `null` to clear it. Return `200 Resource`, `400` for invalid input, `401` without a session, `403` without the administrator role, and `404` for an unknown resource. A repeated assignment has the same effect. Keep tag edits independent of review decisions and publication changes. The prototype implements these semantics locally and renders labels through the existing `ResourceTile` watermark; the original OpenAPI file is not modified.
