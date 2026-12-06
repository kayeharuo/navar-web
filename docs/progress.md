# Progress

## 29 November 2026 - Quote-backed mall capacity and column-name audit

Applied migration 79 to NavAR. Removed the copied `mall.quoted_store_count`, `mall.quoted_tenant_count` and `mall.initial_tier_key` fields. The existing `mall_onboarding.quote_id` relationship supplies quote capacity, floor inputs and preferred tier. Updated mall read/save routes, subscription summaries, inquiry provisioning and subscription preparation to use that source. Actual mall floor count and coverage metadata remain on the mall.

Preserved the old values in an audit-log snapshot before dropping the fields. Robinsons Galleria's manually configured 10-store/8-tenant baseline now has an unpriced Draft quote (7), linked through onboarding; no fee, payment or subscription was fabricated. Manual Draft capacity remains editable through new immutable quote revisions. Finalized/paid quote capacity remains locked, capacity cannot be reduced below active establishments, and the write RPC is service-role-only with Super Admin validation. No mall/store/beacon/application/AR/subscription records were deleted. Protected mall metadata (excluding migrated fields), applications, AR, subscriptions and Fiesta's paid quote matched before/after checksums. Live totals remain 10 malls, 42 stores and 23 beacons.

Created `database-column-prefix-audit.md` and `.csv`. The strict audit covers public/private base tables and excludes Supabase-managed schemas. It identifies 688 columns without the full owning-table prefix: 488 own-column exceptions (448 in 68 public tables, 40 private) and 200 foreign-key exceptions. Established abbreviations and foreign keys are documented separately; other names were not renamed. Mall's remaining naming exception is `is_subscription_test`.

Validation: nine focused migration/capacity/agreement/latest-AR tests passed, including immutable quote revision compatibility and linked-quote subscription display. Migration was tested with live rollback before applying. A second rolled-back live check confirmed Draft revision preservation and paid-quote protection. Live mall/subscription reads pass, no runtime database function references removed fields, and new RPC grants were verified. Frontend focused lint, backend syntax and production build passed (existing bundle warning); security advisor findings are unchanged.

## 27 November 2026 - Direct image downloads, contrast and coordinate grid

Single-floor PNG/JPG exports now download as the image itself; ZIP is used only for multiple image files. PDF remains one document with a page per selected floor. Export names and format labels follow the chosen floor count.

Kept opacity at 0â€“100% and added a separate Contrast slider from -100 to +100, with zero preserving the original appearance, negative values softening contrast and positive values strengthening lines. Contrast is applied only to the original plan image, not nodes, grid or legend. Added an X/Y grid toggle, enabled initially, with image-pixel coordinate labels and major/minor lines. The shared grid renderer is clipped to the original floor-plan bounds; exports follow the same grid toggle, opacity and contrast settings. View settings do not alter map or calibration records.

Seven focused export/selection tests passed. Isolated browser tests verified direct PNG/JPG downloads, one-page single-floor PDF, two-image ZIPs and a two-page PDF; contrast changed the drawing, and exported grid-on/grid-off pixels differed as expected. No live writes were made. Production build passed; focused lint has no errors, with existing editor hook and bundle-size warnings remaining.

## 27 November 2026 - Empty clipboard paste guards

Hardened graph paste against empty or stale clipboard shapes and guarded the first pasted node before selecting it. Empty copy clears the clipboard and reports no selection; empty paste cannot mutate history or select a nonexistent node. Paste controls tolerate missing clipboard node lists, and copied edges must reference pasted nodes. Five selection/export regression tests passed. Isolated browser checks confirmed empty keyboard paste leaves the editor visible, valid cross-floor paste still works, and all exports remain functional, with no live writes. Production build passed; existing hook and bundle-size warnings remain.

## 27 November 2026 - Restore map panning and focus the drawing

Dragging empty space in Select & Move pans again. Rectangle selection has its own Box Select tool; Space-drag and middle-button drag continue to pan in other tools. Fit uses only original floor-plan dimensions, and 100% centers the original image at actual pixel scale. Both hide the legend from the focused viewport until the user pans upward to reveal the white legend area below the drawing. Exports always include the legend. Browser checks verified drag panning through canvas pixel positions, Fit/100% framing, hidden/revealed legend, rectangle selection, cross-floor graph paste and all three export formats without live map writes. Focused lint has no errors and retains three existing editor hook warnings.

## 26 November 2026 - Map visibility, floor exports and selection copying

Increased placed node markers and icons; icons are visible by default. Added a floor-plan opacity slider that affects only the background image. A shared canvas legend renderer extends every displayed/exported plan with a white footer containing node types, edge types, inactive-node meaning and the mall/floor label. Original image coordinates and calibration bounds remain unchanged.

Export floors opens a floor checklist and PNG/JPG/PDF choices. Images download in one ZIP with a file per selected floor; PDF downloads as one A4 document with one image page per selected floor. Exports include current unsaved editor changes and the selected opacity without saving anything to the database. Rendering bounds image memory, reports failures, and includes the legend in every format. The existing ZIP utility now accepts binary bytes as well as analytics CSV text; CSV behavior is preserved.

Select mode supports dragging a rectangle around nodes and their connecting edges, with Shift adding to selection. Space-drag or middle-button drag pans. Copy selection / Ctrl+C copies nodes plus in-floor connecting edges; switch floors and use Paste / Ctrl+V. New node/edge IDs are generated and edge direction/type retained. Beacon assignments are not duplicated. Cross-floor store/stall links are cleared for reassignment, conflicting landing groups are cleared, and oversized selections are rejected instead of clipping the graph. Pasting remains an unsaved, undoable editor change.

Validation: 32 focused selection/export, analytics ZIP, automatic-floor-connection and snapshot/beacon regression tests passed. Isolated browser checks exercised rectangle selection, cross-floor graph paste, opacity, two-file PNG/JPG ZIP downloads and a two-page PDF; exported PNG and editor legend were visually inspected. No live map writes were made. Production build passed; focused lint has no errors and retains three existing editor hook warnings. Existing bundle-size warning remains.

## 24 November 2026 - Agreement labels follow the current subscription

Removed hardcoded Setup labels from application lists/details and the AR list's fallback. A shared formatter shows Onboarding before a subscription starts and the current contract's readable status thereafter. Historical application versions also reflect the mall's current subscription. No onboarding contract or payment is created or modified. Five focused tests passed, covering list/detail consistency, inactive historical contracts, pre-subscription state, subscription statuses and latest-AR regression. Existing virtual Draft rows are not proof of payment: Minglanilla's recorded onboarding request is still pending, and Robinsons has no recorded onboarding payment request. Those records were left untouched.

## 24 November 2026 - Latest AR status in mall summaries

Mall summaries incorrectly hid AR status without a subscription and queried AR only for the latest application. They now select the highest existing AR development version across the mall's applications, regardless of subscription or a newer application awaiting development. Latest Application remains independent. The shared response fixes Mall Management, its info panel and Dashboard and includes `arDevelopmentVersion`. A dash now means the mall actually has no AR development. Four focused tests passed. Read-only live route checks confirmed Minglanilla V1 Testing, South Town V1 On Hold, SM Seaside V1 Live despite its V2 application, and Gaisano Fiesta V2 Node Mapping. No database records were changed.

## 24 November 2026 - Publication handover, protected cleanup and ticket presentation

Never delete records belonging to Gaisano Fiesta Mall (12), SM Seaside City Cebu (5), or Robinsons Galleria (21). This cleanup explicitly excludes all three. Before/after fingerprints matched for 1,653 related records across 67 tables.

Applied migration 78: publication serializes by mall and automatically changes an older Live AR version to Unpublished when its replacement becomes Live. Existing readiness, payment and mall approval guards remain in force. Beacon ticket states are Faulty, Investigating, Under Maintenance and Resolved; old producers sending Pending are normalized to Faulty at the database boundary. Ticket badges and timeline actions use readable capitalization, including Marked as Faulty. Removed Pending filters, counts and approval controls.

Ran the reviewed, transactional `cleanup_unlinked_applications_and_subscriptions.sql`, first with rollback and then committed. Ayala Central Bloc application 15 and SM J Mall application 10 retain their IDs and become Draft; floor plans, entry points and submission details were cleared. Removed contracts 6 (South Town Centre), 9 (Gaisano Tabunok), and 12 (SM Hyper Market), which had no Live AR; the last had four related suspension records. Original submissions, subscriptions and suspension history are retained in owner-only `app_private.workflow_cleanup_archive`. No mall profiles, onboarding payments, store records, conversations or protected mall records were deleted. This is a one-time cleanup, not an automatic subscription deletion rule: first subscriptions must still be allowed before publication.

Minglanilla's notes contained internal onboarding intake text, and the flex layout shrank its notes box below the text height. Notes now retain their full height and wrap long URLs; edit fields have a proper multiline layout. Replaced that mall's internal intake notes with a brief description. Removed Accessible from edge type choices and new automatic edge generation; elevator/ramp/stair connector types retain their separate meaning. Historical edge data remains readable without rewriting saved snapshots. Onboarding store capacity remains one combined total for stores and stalls; no separate stall quota was introduced. Removed the requested paid-map-update explanatory sentence from System Settings.

Validation: 16 focused database/editor tests passed, including publication handover, stale-publication rejection, cleanup exclusions/idempotency, ticket compatibility and automatic connector edges. Browser checks verified long notes fit their container, Pending is absent and timeline casing is correct. Production build passed; focused lint has no errors, with three pre-existing node editor hook warnings. Live checks confirm enabled triggers, private archives, no unsupported ticket states and no mall with multiple Live versions. Existing bundle-size warning remains.

## 24 November 2026 - Mall forms, establishment capacity, beacon health and exports

Brand editing preserves stored categories, including older categories outside the standard dropdown. Consolidated the two extra Leylam brands into the brand used by Gaisano Fiesta; preserved all four real store records and archived the original references in the audit log. Mall lists use creation time descending in Mall Management and Dashboard. Mall information displays operating hours Sunday through Saturday. Add/edit forms expose store and tenant counts and prefill linked onboarding counts and floor areas. Linked quote counts remain authoritative; capacity includes both stores and stalls plus paid, approved stall additions.

Applied NavAR migrations 74â€“77. Database guards enforce active establishment capacity, including reactivation and mall transfers, while preserving the existing requirement for approved post-publication additions. Beacon health now controls `node.node_is_active`; unavailable nodes and incident edges are excluded from normal navigation reads. Recovery restores availability. A replacement can take a deactivated beacon's assignment without affecting other AR versions, and assignment counts remain accurate. Mobile clients with cached graphs must refresh their data to observe database changes. Service-backed map editing retains access to inactive nodes and displays their state.

Beacon tickets failed because unassigned floor IDs were sent as null values in a bigint lookup. The endpoint now excludes null lookup IDs and supports tickets without assigned beacons/floors. Mall, brand, store and beacon operations use shared success/failure dialogs styled like the existing application modals.

The analytics export below is superseded by Download CSV Tables: a ZIP containing 12 rectangular CSV datasets and a README. Each table has one header, escaped UTF-8 values and spreadsheet formula protection. Print / Save PDF provides the report's charts and selectable text with a dedicated print layout.

Verification: 22 targeted backend tests passed; focused frontend lint and production build passed (existing bundle-size warning). Rolled-back live database checks covered beacon fault/recovery/replacement and capacity rejection, leaving no permanent test changes. Read-only live endpoints verified mall ordering, onboarding capacity, duplicate cleanup and ticket loading. Isolated browser checks with intercepted writes covered stored category retrieval, success/failure dialogs, quote counts/floor areas, weekday order, capacity controls, ticket rendering, ZIP download and selectable-text PDF generation. Windows successfully extracted all 13 ZIP entries and parsed the mall CSV.

## 24 November 2026 - Database analytics, complete CSV and dashboard refresh

Replaced Analytics sample series, rankings, user counts and financial totals with a Super Admin-only `/api/analytics` report. Navigation uses `navigation_session`, store/node destinations and lifetime recorded history for first-time/returning classification. Dates and hourly buckets use Asia/Manila; default range is the latest 30 calendar days and explicit ranges may span up to 366 days. Empty periods keep real zero counts and unavailable rankings/durations. The backend paginates source reads rather than accepting the default row cap. Paid payment requests are authoritative; legacy `payment` records with matching mall/reference are excluded to prevent double counting. Pending and reconciliation-flagged records are excluded. Current active annual subscription value is separate from recorded period payments.

Export All CSV downloads one UTF-8 CSV of the displayed report snapshot, with uniform columns and a Section field covering summary, all chart data, user types, monthly payments, payment types, mall breakdown, store rankings, definitions and data-quality counts. Embedded commas/quotes/newlines are escaped and spreadsheet formula prefixes are neutralized. No raw mobile identities are exposed. Chart window tabs do not truncate the exported report period.

Dashboard AR Usage uses the same report. Existing database-backed dashboard cards now refresh on relevant database events, focus and a 60-second polling fallback; recent-activity failures show errors rather than empty history. The subscription response includes an as-of timestamp for expiry calculations. Read-only live verification reconciled 123 navigation sessions (67 SM Seaside, 56 Gaisano Fiesta), 2 Live malls and PHP 32,229.75 in recorded payments for 26 Octoberâ€“24 November 2026. No analytics records were inserted or changed.

Validation: six targeted analytics/export tests cover Manila boundaries, historical user classification, duration validity, payment deduplication, empty data, pagination, authorization, CSV completeness/escaping and failure handling. Browser checks exercised the actual CSV download, every exported section, date-picker empty states and matching dashboard totals. Frontend lint and production build passed.

## 25 October 2026 - Beacon links per AR version

Beacon add/edit now loads actual AR development IDs, nodes and saved assignments for the mall. Each version has a single optional node selector; counts come from real assignments. Backend validation rejects duplicate versions and mismatched nodes. Applied backend-only SECURITY INVOKER RPC `save_beacon_with_assignments` to save beacon details, links and battery changes atomically. The existing unique constraint enforces one node per beacon per AR development. AR Development now displays the same bidirectional For Revision / Approved application-flow arrow as Application Management.

Verification: two focused tests pass (including PostgreSQL transaction rollback and cross-mall/version rejection), focused frontend lint and backend syntax pass, production build passes with the existing bundle-size warning, and the live mall read-back endpoint passes. Live RPC existence, role privileges and validation were verified. Browser interactions were not tested.

## 25 October 2026 - Beacon assignment table spelling

Applied `rename_beacon_node_assignment` to the NavAR Supabase project. Renamed the table in place, its four named constraints and two named RLS policies; updated the live `save_node_map` function in the same transaction. Verified the table OID, row count (0 before and after), all grants, three policies and six constraints are preserved, and no database function references the old spelling. Updated SQL setup/verification/rollback scripts and current usage documentation. Mall Management uses `beacon` directly and needs no JavaScript changes. External Unity clients must query `beacon_node_assignment`. Historical comparison snapshots below retain the original spelling.

## 21 October 2026 - Application and AR workflow

Implemented the super-admin workflow and database/backend support described in [the handoff](navar-workflow-handoff.md). No mall screens, wallet/payment changes or renewal logic. Migration 23 remains unapplied. Existing uncommitted edits preserved.

Files created:
- navar/navar-backend/database_schema/23_application_ar_workflow.sql
- navar/navar-backend/database_schema/23_workflow_prechecks.sql
- navar/navar-backend/database_schema/23_workflow_verification.sql
- navar/navar-backend/database_schema/23_workflow_rollback.sql
- navar/navar-backend/modules/applicationManagement/arService.js
- navar/navar-backend/modules/applicationManagement/subscriptionGate.js
- navar/navar-backend/modules/applicationManagement/mallWorkflowRoutes.js
- navar/navar-backend/modules/applicationManagement/reminders.js
- navar/navar-backend/modules/applicationManagement/workflow.test.js
- docs/navar-workflow-handoff.md and docs/progress.md

Files changed:
- navar/MD files/context/CONTEXT.md (nodes are versioned)
- navar/navar-backend/modules/applicationManagement/routes.js and versionRules.js
- navar/navar-backend/modules/applicationTesting/routes.js
- navar/navar-backend/modules/nodeMap/routes.js
- navar/navar-backend/server.js
- navar/navar-frontend/src/pages/ApplicationManagement.jsx and ApplicationManagementTesting.jsx
- navar/navar-frontend/src/components/applicationManagement/ApplicationsTable.jsx, ApproveModal.jsx, RequestRevisionModal.jsx, ReviewPanel.jsx, ThreadTab.jsx
- navar/navar-frontend/src/components/arDevelopment/ARDevTable.jsx, ARDevDetail.jsx, ThreadModal.jsx
- Renamed AR component SuspendedModal.jsx to OnHoldModal.jsx
- navar/navar-frontend/src/styles/applicationManagement/applicationManagement.css and styles/arDevelopment/arDevelopment.css

Manual tests, assumptions, Unity query changes, subscription callback signatures, remaining integration work and click-by-click Supabase steps are in the handoff. The backend guard/service suite passes 9 tests; focused lint and backend syntax checks pass; production frontend build passes with a large-bundle warning. No SQL migration or workflow mutation was executed. Unity must select nodes, edges, beacon_node_assigment and calibration by the Live AR version under its existing RLS policies.

Subscription hooks: isOnboardingPaid, isFirstSubscriptionPaid, isSubscriptionValid (permissive TODO stubs), getMapUpdateAllowance (current contract snapshot/null), plus bound AR service tryPublish(arDevelopmentId).


## November 29, 2026 ? Retire three unused tables

Applied migration 80 to NavAR: removed empty analytics_daily_snapshot, analytics_hourly_snapshot, and account_invite tables. Migration locks the tables, aborts if any contains records, and uses DROP TABLE RESTRICT without CASCADE. No mall records were removed. Updated current-schema.sql. Confirmed no runtime references in Super Admin frontend/backend, database functions, or scheduled jobs. system_settings remains intact: Super Admin settings use subscription_tier/navar_rate_card; BeaconConfigTab defines its UUID locally. External client usage remains unverified.

## November 29, 2026 — Synchronize Lucid ERD

Updated Copy of ERD FOR NAVAR (eeb3a9cf-6e48-40eb-bef3-4c896371bfd7) against the live database: 88 public tables plus auth.users identity reference, all column names and PK/FK markers, 188 relationship lines covering 191 foreign-key constraints (three redundant single-column constraints are subsumed by composite constraints). Kept system_settings. Removed four obsolete diagram entities including the three retired tables and nonexistent store_additional_info; corrected beacon_node_assignment spelling. Existing Inter 10 pt bold table text, white tables and black 5 px borders/connectors retained. Solid identifying relationships require the foreign key to form part of the child primary key; others are dashed. Endpoint optionality and maximum cardinality follow nullable foreign keys and unconditional unique indexes. Added notation key. Verified zero field/cardinality/style mismatches, zero font issues, and no table overlap, text overflow, disconnected endpoints, lines through table boxes, or labels covering other items. Shared connector segments remain in this large overview; line jumps are enabled. Inspected a sample PNG export. Original schema/style record and final verification are saved in docs/erd-*.json. No database data or frontend/backend runtime code changed in this ERD task.

## December 1, 2026 — Restore the ERD's original arrangement

At the user's request, restored the original x/y positions and widths of all 56 surviving original entities in Copy of ERD FOR NAVAR from the November 29 backup. Verified every retained original position/width within 0.01 px. Kept the current schema fields and 188 corrected relationships. Placed the 33 added entities in unused space without rearranging existing entities; moved the notation key outside the original layout. No database changes. Lucid enforces increased minimum heights for tables with added fields, leaving nine overlaps among original entities. Requested the user's choice between minimal spacing adjustments and keeping the exact layout with additional non-key columns in table notes; that decision is pending. Do not apply automatic layout again. Captured the pre-restoration state in docs/erd-before-layout-restore-2026-12-01.json. The November 29 no-overlap verification describes the superseded auto-layout, not this restored arrangement.

## December 1, 2026 — Resolve ERD overlaps while keeping the original arrangement

User authorized local spacing adjustments and requested nearby new tables. Applied small overlap-separation moves to 18 of 56 original entities (largest shift about 205 px); the rest retain original positions. Repositioned 33 added tables near related original sections, replacing previous distant rows. New cards are 650 px wide; widened six original cards by 7–27 px so all tables keep uniform Inter 10 pt text without auto-shrinking. Preserved 89 entities and 188 relationships with 5 px relationship lines. Verified no table overlap, text overflow, disconnected endpoints or relationship-label collisions. Rerouted connectors using native routing and endpoint-side selection without rearranging the tables, and put table cards above connectors; dense connector crossings/shared routes remain. Inspected a PNG preview. No database changes. The earlier pending layout choice is resolved by this request. See docs/erd-lucid-layout-verification-2026-12-01.json.
