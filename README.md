# CBC Senior School Academic, Staff, Student & Tender Management System

A full-stack, modular management system built for **Kenya's Competency-Based Curriculum / Education (CBC/CBE) Senior School tier (Grades 10, 11, and 12)**, aligned with government regulations from **MoE, KICD, KNEC, TSC, NEMIS/KEMIS, and PPADA (2015) / AGPO**.

## Regulatory Alignment Implemented

- **KICD Senior School Curriculum:**
  - Enforces **7 learning areas per learner**: **4 Compulsory Core** (`English`, `Kiswahili / KSL`, `Core or Essential Mathematics`, `Community Service Learning [CSL]`) + **3 Pathway Electives** across **STEM**, **Social Sciences**, and **Arts & Sports Science**.
  - Supports **Single**, **Double**, and **Triple Pathway** school configurations.
- **KNEC Competency-Based Assessment (CBA) & KCBE Certification:**
  - Native **8-Point Achievement Scale** (`EE1=8`, `EE2=7`, `ME1=6`, `ME2=5`, `AE1=4`, `AE2=3`, `BE1=2`, `BE2=1`)—no legacy A–E mean grades.
  - Cumulative **15-15-70 KCBE Certification Tracker** (Grade 10 SBA `15%` + Grade 11 SBA `15%` + Grade 12 Summative `70%`).
  - **CSL Portfolio & Logbooks** across Citizenship, Life Skills, Action Research, and Social Entrepreneurship.
- **Students, Placement & Capitation (NEMIS/KEMIS & MoE):**
  - Grade 9 → 10 placement intake using **KJSEA (60%) + Junior School SBA (40%)** composite score and permanent **KNEC Assessment Number** + **NEMIS UPI**.
  - **NEMIS CSV Export** and **MoE Votehead Fee/Capitation Ledger** (`Tuition`, `Operations/EWC/LT&T`, `RMI`, `Activity`, `Medical/SMASSE`, `SSW`, `Boarding`).
- **Staff & Governance (TSC & BOM):**
  - Dual workforce directory for **TSC Teachers/Administrators** (TSC Number, lesson loads, **TPAD** termly appraisals) and **BOM Support Staff** (contracts, Support Staff Wages).
  - Board of Management (BOM) governance committees and staff leave workflow.
- **Tender & Procurement Compliance (PPADA 2015 / PPAD Regs 2020 / AGPO):**
  - Annual Procurement Plan, Supplier Registry with `KRA PIN`, `TCC`, and `AGPO` expiry checks.
  - Full state-gated procurement pipeline: `Requisition` → `Principal (Accounting Officer) Approval` → `Floating` → `Committee Evaluation` → `Award & LPO/LSO` → `Sec. 48 Inspection & Acceptance Certificate` → `Payment` (payments are strictly blocked without a passing Sec. 48 Inspection Certificate).
  - Live **30% AGPO Reservation Compliance** gauge (Youth, Women, PWDs) and Asset Disposal Register.
- **Extensible Module Registry:**
  - Core and future modules (`Timetabling`, `Lab & Library Inventory`, `M-Pesa & Parent Portal`, `KNEC/NEMIS API Sync`) are managed via `app/core/module_registry.rb` and `system_modules` so new capabilities plug in cleanly later.

## Documentation

- [docs/RESEARCH.md](docs/RESEARCH.md): how MoE, KICD, KNEC, TSC and PPADA expect a Senior School to run, and where each rule is enforced in code
- [docs/ROADMAP.md](docs/ROADMAP.md): features to add later, plus a step-by-step guide to adding a module

## Requirements

Only macOS's built-in **Ruby 2.6+** and **sqlite3** CLI. No gems, no npm, no internet.

## Quick Start

```bash
cd /Users/lycht/Documents/Epsilon/projects/cbc
./bin/start
```

Open **http://localhost:4567** in your browser.

### Demo Accounts (Password for all: `cbc2026!`)
| Role | Username | Key Permissions |
| :--- | :--- | :--- |
| Principal (Accounting Officer) | `principal` | Full system & tender/leave approvals |
| Deputy Principal (Academics) | `deputy` | Curriculum, placement, TPAD, assessments |
| Senior Teacher (STEM) | `teacher` | SBA/CBA grading, CSL logbooks, own TPAD |
| School Bursar | `bursar` | Capitation, voteheads, fees, tender payments (after Sec. 48) |
| Procurement Officer | `procurement` | Annual plan, suppliers, tenders, LPO/LSO, Sec. 48 inspection |
| BOM Chair | `bomchair` | Governance oversight, BOM approvals, reports |

## Running Automated Tests

```bash
./bin/test
```

## Resetting the Database

```bash
./bin/reset-db
```
