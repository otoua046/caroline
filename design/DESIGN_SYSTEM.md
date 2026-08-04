# Caroline dashboard design system

## References and design lock

The accepted references are the PNGs in `design/concepts/`. Caroline follows their operations-dashboard language: a **true white** content surface, a cool near-white sidebar, deep navy navigation/actions, and restrained muted teal secondary actions. No cream, gradients, faux data, or bento grids are permitted.

`matter-workspace.png`, `caroline-activity.png`, and `chat-with-caroline.png` are explicitly named accepted concepts derived from the verified production empty states. They are concept references, not the final verification evidence. Final browser captures are retained separately in `design/screenshots/`, with route and viewport in each filename.

## Visible-copy inventory

Persistent desktop navigation: Overview; Clients; Matters; Consultations; Tasks & deadlines; Documents; Caroline activity; Chat with Caroline; Users & access; Integrations; System health; Settings.

Shared controls: Search or type a command…; Sign out; Create client; Create matter; Create task; Add deadline; Add note; Register document; Chat with Caroline.

Runtime state language is deliberately data-neutral: No clients yet; No matters yet; No open tasks; No upcoming deadlines; No documents yet; No recent Caroline activity; This workspace is ready for its first record; Data is unavailable; Chat is unavailable; Not configured; Unknown; Unavailable. Runtime pages must never show concept names, staff names, dates, scores, or example records.

## Tokens

| Token | Value | Use |
| --- | --- | --- |
| `--background` | `#ffffff` | main page / panels |
| `--sidebar` | `#f8fafc` | navigation rail |
| `--navy` | `#06265a` | primary actions / active nav |
| `--navy-ink` | `#0b2354` | heading / primary text |
| `--teal` | `#007d86` | secondary action / chat |
| `--muted` | `#60708e` | secondary text |
| `--line` | `#dce4ef` | all dividers / 1px borders |
| `--amber` | `#b96d00` | deadlines only |
| `--burgundy` | `#a61221` | overdue / urgent deadline only |
| `--radius-sm` | `4px` | inputs, tabs |
| `--radius-md` | `8px` | panels, buttons |

## Typography and icons

Use `Inter`, system sans fallbacks, with 600–700 headings and 400–500 operational copy. Desktop H1: 32px/40px; page section heading: 19px/26px; body: 14px/21px; labels and controls: 14px/20px; metadata: 12px/18px. Lucide line icons are 20–22px, 1.8px stroke, navy by default; teal only for chat/secondary emphasis. All icons use the same outlined, square-free treatment.

## Layout and density

Desktop uses a 276px fixed sidebar, a 84px utility header, and an open main content column with 20–28px page padding. Statistic bands use vertical 1px rules rather than tiles. Primary content is an open table/list or a maximum three-column panel layout with 1px borders and 8px radius. Controls are 36–42px tall. Avoid shadows except a nearly imperceptible active focus ring.

## Page and state inventory

Protected routes: Overview; Clients; client detail; Matters; matter tabs (Overview, Parties, Documents, Tasks, Deadlines, Notes, Timeline, Caroline activity, Chat); Consultations; Tasks & deadlines; Documents; Caroline activity; Chat with Caroline; Users & access; Integrations; System health; Settings.

Each page provides loading, error, and zero-record states. Empty-state structure: small outlined Lucide icon circle, concise title, factual secondary sentence, then an allowed contextual action where authorization permits. Tables preserve headers on desktop; mobile presents accessible stacked rows or a clear empty state.

## Responsive rules

At `< 900px`, the sidebar becomes a top mobile bar with a sheet menu. Main padding becomes 16px. At `< 640px`, statistic band is a two-column rule grid; panel layouts stack; tables switch to definition-list rows. The matter workspace has a horizontally scrollable tab row and chat fills remaining viewport height. Targets remain at least 44px on touch. Motion is limited to focus/hover and disabled for reduced-motion preferences.

## Above-the-fold allowed copy

Only persistent nav, page title, relevant factual state labels, context labels (Matter, Client, Deadline, Due, Status), and the shared controls listed above are allowed. The concept’s illustrative names, dates, counts, avatars, and activity prose are not allowed at runtime.

## Component families

`AppShell` (sidebar, utility bar, mobile header); `PageHeader`; `StatsBand`; `Panel`; `DataTable`; `EmptyState`; `Status`; `ActionButton`; `Field`; `RecordForm`; `MatterTabs`; `ChatPanel`. The container model deliberately remains lists/tables/bands/panels—never a decorative card-grid.
