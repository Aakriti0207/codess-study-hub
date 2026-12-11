# Codess Cafe Study Hub

Codess Cafe is a Flutter web prototype for discovering course resources, reading PDFs, saving study material, and submitting student-created resources for moderation. It includes a local mock administrator workspace at `/#/admin`.

This is a functional prototype, not a production-ready backend. Authentication, authorization, uploads, moderation, reports, and persistence are simulated in the client and on the current device.

## Technology

- Flutter and Dart
- `go_router` for application routes
- SharedPreferences for local demo metadata and preferences
- `pdfrx` for PDF preview and reading
- `file_picker` for local PDF selection

## Local setup

Install the Flutter SDK and a compatible browser, then run:

```powershell
flutter pub get
flutter run -d chrome
```

Run static analysis and the widget/repository tests:

```powershell
flutter analyze
flutter test
```

Build the optimized web application:

```powershell
flutter build web --release --no-web-resources-cdn
```

The output is written to `build/web`.

## Demo access

### Student

Choose **Sign in** in the homepage header and continue with the default **Student** role. The same dialog opens when a student action requires a session. No password or external account is used. Use the homepage account menu to open your profile, switch demo roles, or sign out.

### Administrator

Choose **Sign in** on the homepage, select **Administrator**, and choose **Continue as demo administrator** to open the admin workspace. If already signed in, choose **Switch demo role** from the homepage account menu. The direct link `/#/admin` also works. The admin workspace has controls for returning as the demo student and signing out.

The mock administrator has moderator capabilities for submission reviews, reports, and publication management. Administrator-only permissions are required for display tags and the read-only catalogue view. These checks are client-side prototype behavior, not security controls.

## Demonstration workflow

1. Sign in as the demo student and open **Contributions**.
2. Select an institution, programme, semester, and course; choose a resource type and content format.
3. Select a real PDF (up to 20 MiB), complete the rights basis and declaration, and submit it.
4. Confirm the contribution is pending in **Profile**.
5. Return to the homepage in the same tab and use the account menu to switch to **Administrator**. Open **Contributions**. Refreshing or opening a new tab loses the in-memory PDF bytes.
6. Search for the submission, inspect its course and rights metadata, and preview the uploaded PDF.
7. Add review notes and approve or reject it. Approval publishes the resource and awards 10 demo points once; rejection stores feedback and awards no points.
8. For an approved submission, assign or clear an optional display tag in **Resources**. Return to the student platform and open the matching subject to see the resource and tag.
9. Save the published resource, then unpublish it from the admin **Resources** page. It will no longer appear in public resources or Saved Resources.
10. Use **Report Resource** in the PDF reader to submit a report, then resolve or dismiss it in the admin **Reports** page. Reporting does not automatically unpublish a resource.

Fixture PDFs in student-facing resources use the bundled example document. Submitted contributions instead use the selected file bytes retained in memory for the current app session; the bundled example is never substituted for a submitted PDF.

## Research architecture and API contracts

- [Student Learning Platform OpenAPI v1](docs/api/student-learning-openapi.yaml)
- [Prototype contract audit](docs/architecture/prototype-contract-audit.md)
- [Phase 4.2 contracts](docs/architecture/phase-4-2-contracts.md)
- [Entity relationship diagram](docs/architecture/ERD.svg)
- [Backend architecture](docs/architecture/Backend%20Arch%20-%20Codess.svg)
- [User workflow](docs/architecture/User%20Workflow.png)

The OpenAPI specification is unchanged. The mock follows its contribution review, report, publication, role, and catalogue boundaries where the fixture model supports them. `adminTag` remains a proposed extension documented in the audit; it is implemented locally but is not present in the original specification.

## Prototype limitations and deployment

- There is no backend, shared cloud storage, production authentication, or server-enforced authorization. Local demo data is not shared across devices or users.
- Contribution metadata and moderation state persist locally, but uploaded PDF bytes are held only in memory. After restarting the app, the submission remains in the queue, while its preview and approval are unavailable. The admin review UI explicitly blocks approval if those bytes are missing.
- The fixture catalogue flattens programme, curriculum, course, and syllabus relationships and uses local identifiers. The catalogue admin page is intentionally read-only rather than offering misleading or destructive controls.
- The original API does not specify a contribution-points amount. This demo awards 10 points per approved contribution as a local prototype rule.
- The UI and document previews are illustrative; no real cloud storage or production file-access URLs are used.

Publish the contents of `build/web` to an HTTP static host. Serve `index.html` at the deployment root and keep the generated asset directories alongside it. The build flag above loads the Flutter renderer from those local assets. Flutter reads routes such as `/#/admin` and `/#/profile` from the URL fragment, so direct navigation and refresh work without SPA rewrites. If deploying under a subdirectory, add `--base-href /your-subdirectory/` to the build command and include that prefix in the demo links.

To check the release locally, run `python -m http.server 8000 --directory build/web` and open `http://localhost:8000/#/admin`.
