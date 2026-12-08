# CLAUDE.md — Önbüro Görevler

Hotel front-office task app (Grand Sapphire, Cyprus). Next.js 14 App Router + plain JS + Supabase, deployed on Vercel. **UI text and code comments are Turkish; keep them Turkish.** Long description: `PROJECT.md`.

## Working rules (read first, saves tokens)

- Read only the file you need. Use the map below, then `grep -n` for a function name. Do not read whole files "to get context".
- **Never open:** `onburo/app/globals.css` (unless styling), `migration_v36.sql`, `migration_v37.sql` (huge training seed, module was dropped in v39), `schema.sql` (unless changing the database).
- Task screens are split by feature (see the map). Find a component with grep, then view only that range.
- Plain JavaScript, no TypeScript. No linter or CI; the only test is `node --test test/presence.test.mjs` (in `onburo`). Verify with `npm run build` only when asked or when touching build-sensitive code (imports, `'use client'`, routes).
- Do not add dependencies without asking. Do not reformat files you are not changing. Keep answers short.
- Never run SQL against the live database or push to `main` without being asked. Migrations are applied by hand in the Supabase SQL Editor.

## Commands

```
cd onburo && npm install
npm run dev      # local
npm run build    # production build check
```

Env (Vercel / `.env.local`): `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, `PIN_PEPPER` (never change), `CRON_SECRET`, optional `RESEND_API_KEY`, `MAIL_FROM`, `APP_URL`.

## Map (what lives where)

| File | Owns |
|---|---|
| `app/page.js` | `Main` state (`c` context object), `App` |
| `app/login.js` | login screen |
| `app/common.js` | shared constants and small helpers (shifts, categories, names, sorting) |
| `app/data.js` | `useLoad`, `useTaskScreen`, `fetchAll`, `Loaded`, `PageHead` |
| `app/task.js` | `Task` card and task grouping |
| `app/views.js` | Mine, ShiftView, Requests, Unassigned |
| `app/taskform.js` | TaskForm, CancelForm, NotesPanel, PresetForm |
| `app/report.js` · `manage.js` · `users.js` | Report · Manage · Users |
| `app/shell.js` | `PAGES` map (add new pages here), sidebar / bottom bar, hash routing |
| `app/ui.js` | `Icon`, `Modal`, `ask()`, `toast()`, `Menu`, `Field`, `DateInput`, `TimeInput`, `Segmented`, `SearchBox`, `Loading`, `LoadError`, `Empty`, `Msg`, `errText` |
| `app/checklist.js` | sub-items list / editor, cash handover form, `TASK_SELECT` |
| `app/groups.js` · `plan.js` · `leave.js` · `ops.js` · `setup.js` · `announce.js` · `handover.js` · `audit.js` · `usage.js` · `settings.js` · `perms.js` · `roles.js` · `notify.js` | one screen or feature each |
| `app/api/login`, `users`, `me`, `cron`, `kur` | server routes (service role only here) |
| `lib/util.js` | time zone, `occursOn`, `dueFor`, `zonedIso`, `GROUPS`, `LEVELS`, `powerOf`, `canTake` |
| `lib/presence.js`, `shiftplan.js`, `hotelimport.js`, `hotelstats.js`, `beo.js` | pure parsers / calculators (testable in Node) |
| `lib/prefs.js`, `supabase.js`, `nostore.js`, `image.js` | prefs, client, server fetch, JPEG compression |
| `supabase/migration_vN.sql`, `schema.sql` | database (latest: v42) |

## Code conventions

- Files that use hooks start with `'use client'`. Screens receive `c` (context: `me`, `isMgr`, `isAdmin`, `can(module, act)`, `names`, `people`, `catList`, `ver`, `bump`, `patch`, `edit`…) and `Head` (page header) as props.
- Loading data: `useLoad` / `useTaskScreen` in `data.js`; `fetchAll()` for lists that can exceed 1000 rows. Reload on `c.ver` (live updates bump it). Call `c.bump()` after writes.
- UI feedback: `toast()` for results, `ask()` instead of `confirm()` / `prompt()`, `Modal` for dialogs (`useModalClean()` after saving), `errText(error)` for messages, `Msg` for inline errors.
- Forms: `Field` wraps one input and wires label / hint. Use `DateInput` / `TimeInput`, not native pickers.
- Styling: CSS variables in `globals.css`, existing class names (`btn`, `btn ghost`, `card`, `badge`, `notice`, `pills`, …). Support dark theme by using variables, not hex colors.
- Supabase writes can return **0 rows without an error** (RLS). Use `.select('id')` and check `data.length`, as `writeTask` does.
- Categories are looked up **by name** in code: `Misafir&Takip`, `Checklist`, `Yönetim`, `Grup`. Do not rename them.

## Time rules

- Hotel time zone is `Europe/Nicosia` (DST). Never hard-code `+02:00` / `+03:00`. Use `todayStr`, `opDayStr`, `zonedIso`, `dueFor`, `dateOf`, `timeOf`, and SQL `at time zone 'Europe/Nicosia'`.
- Shifts: A 08–16, B 16–24, C 00:01–08:00 **of the next day**. C task: `due_date` = shift day, `due_at` = next day ≤ 08:00. Operational day = 08:00 → 08:00 (`opDayStr`).

## Database rules

- Every change = new `supabase/migration_vN.sql` (next is **v43**) **and** the same SQL added to `schema.sql` (it currently stops at v28 + v40 + v42; v29–v32 are separate files, v33–v38 are superseded by v39).
- New table checklist: `enable row level security`, policies, **explicit `grant … to authenticated` / `service_role`** (this project does not auto-grant; v27 missed it and v29 needed v30), realtime `alter publication` if the UI listens, audit trigger if changes matter.
- Functions: `security definer set search_path = public`, `revoke execute … from public, anon` (and `authenticated` for trigger functions), then grant what the client needs.
- BEFORE triggers run in **alphabetical order**: `tasks_check_assignee` < `tasks_flag_auto` < `tasks_guard` < `tasks_guard_others` < `tasks_stamp`. Pick names with that in mind.
- Patching functions with `pg_get_functiondef` + `replace` (v28, v40) is fragile; prefer a full `create or replace`.
- Keep the apply-order note at the top of every migration (SQL first, then deploy, or the reverse).

## Domain gotchas

- Three layers: `role` (admin / supervisor / receptionist; RLS) → `user_group` (admin, manager, supervisor, receptionist, santralist, rezidans, bellboy, buggy, trainee) → `power` 1–5. **Admin and Manager are both `role = 'admin'`.** Admin and supervisor power is fixed at 5. Task `level` must be ≤ assignee power.
- Module permissions (`role_permissions`) are enforced in the DB only for `gruplar` and `bilgilendirmeler`; other modules are UI-only.
- "Görev şablonları" in the UI = `task_presets`; recurring definitions = `templates`.
- Tasks with sub-items have no main assignee and are not "unassigned". Misafir&Takip tasks are unassigned by design.
- `auto_assigned` is written only by `apply_plan_assignments()`; a manual assignment clears it. Do not set it from the client.
- `completed_by`, `completed_at` are stamped by the database; do not trust client values.
- `profiles.email` and `notify_email` are not readable by the browser; use `/api/users` (admin) or `/api/me`.
- Server routes must use `noStoreFetch` for Supabase clients (Next caches fetch otherwise).
- Do not change `PIN_PEPPER`; do not log PINs.

## Known open items (do not "fix" silently, ask first)

`profiles.active` default is `true` (public sign-up is closed in live Supabase, keep it closed), missing grants on `role_permissions`, storage policy for cash reports, guest data visible to all groups, cancel stamps set by client, empty `next.config.js` (no security headers), `vercel.json` `schedules` format. Details in `PROJECT.md` §10.

## When finishing a task

State what changed in 1–3 lines, list any migration that must be run (and in which order relative to deploy), and update `PROJECT.md` / this file only if the structure, rules or open items changed.
