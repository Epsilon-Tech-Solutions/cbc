# Roadmap: Features to Add Later

The system is modular. Each feature is a backend module (`app/modules/*.rb`), a UI view (`public/js/views/*.js`), an optional migration (`db/migrations/NNN_*.sql`) and a row in `system_modules`. Four future slots already exist as **STAGED** stubs in the Future Modules Hub.

## How to add a module

1. Write the migration `db/migrations/002_<feature>.sql`. It runs automatically on the next start.
2. Write the backend `app/modules/<feature>.rb`:
   ```ruby
   module CbcModules
     module Timetabling
       def self.register(registry, db, auth)
         registry.get '/api/timetable' do |ctx|
           auth.authenticate!(ctx[:headers])
           { slots: db.query('SELECT * FROM timetable_slots') }
         end
       end
     end
   end
   ```
3. Register it in `app/server.rb`: add `require_relative` and call `CbcModules::Timetabling.register(...)`.
4. Add the UI in `public/js/views/<feature>.js` and an entry in `VIEW_MAP` in `public/js/app.js`.
5. Set `route_path` on the module's `system_modules` row, then enable it from the hub.
6. Add tests in `tests/run_tests.rb`.

## Phase 2 (staged stubs)

| Module key | Feature | Notes |
| :--- | :--- | :--- |
| `timetabling` | Timetable and lesson-load planner | 40-minute slots; CSL at 4 lessons/week; pathway elective blocks; balance against TSC teacher loads |
| `inventory` | Lab, workshop and library stock | Reagent expiry, tool issue/return, KICD textbook ratios; link stock-in to Sec. 48 certificates |
| `mpesa_portal` | M-Pesa and guardian portal | Daraja Paybill/STK reconciliation into the fee ledger; SMS fee and progress alerts; guardian login |
| `gov_sync` | NEMIS / KNEC / PPIP sync | Scheduled exports in the official formats; KNEC CBA upload files; PPIP notices. CSV exports exist already |

## Phase 3 candidates

- **Report cards and transcripts (PDF):** termly CBC report forms with competency comments, and a 15-15-70 transcript.
- **Attendance and discipline:** daily registers, absenteeism alerts, guidance and counselling cases.
- **Boarding and welfare:** dorm allocation, exeat/leave-outs, sick bay.
- **Budgeting by votehead:** budget vs actual per votehead; block spending above the votehead balance.
- **Procurement thresholds:** auto-suggest the method from the PPAD Regulations thresholds; flag likely contract-splitting (Sec. 43).
- **Contract and supplier performance:** delivery ratings, TCC/AGPO expiry reminders.
- **Fixed asset register:** tagging, depreciation, and a link into disposals.
- **Career guidance:** pathway/track counselling and university/TVET placement in Grade 12.
- **Special needs:** IEP tracking and assessment accommodations (for example KSL and Braille).
- **Multi-school / county view:** sub-county officers aggregating several schools.

## Technical hardening (before production)

- Replace the `sqlite3` CLI wrapper with a native driver (`sqlite3` gem) or PostgreSQL.
- Put HTTPS and a reverse proxy in front; set `CBC_AUTH_SECRET` from the environment.
- Add password change/reset, account lockout and per-user (not demo) credentials.
- Back up the database on a schedule.
- Add an audit-log viewer with filters, and CSV export for auditors.
