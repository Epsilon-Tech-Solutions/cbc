# How Government Expects a CBC Senior School to Run (Kenya)

Research notes behind the system's design. Covers Senior School (Grades 10–12) under Kenya's Competency-Based Curriculum / Competency-Based Education (CBC/CBE).

> **Verify before relying on figures.** These notes come from web research on public sources (MoE, KICD, KNEC, TSC, PPRA, plus education news sites). Capitation amounts, votehead splits, procurement thresholds and subject lists change through Ministry circulars. Check the latest PS circulars and KICD curriculum designs before going live. Seeded amounts in the app are illustrative.

---

## 1. Who governs what

| Body | Role in a Senior School | Where the system covers it |
| :--- | :--- | :--- |
| **Ministry of Education (MoE)** | Policy, placement, capitation (FDSE), fee guidelines, school categories | School profile, capitation, voteheads |
| **KICD** | Curriculum: pathways, tracks, learning areas, lesson allocations | Curriculum matrix, 7-subject validation |
| **KNEC** | Assessment: SBA, national summative, KCBE certification, Assessment Numbers | Assessments, 8-point scale, 15-15-70 transcript |
| **TSC** | Registers, deploys and appraises teachers and administrators (TPAD) | Staff (TSC), TPAD appraisals |
| **Board of Management (BOM)** | Governance, finances, hiring non-teaching staff, procurement oversight | BOM roster, BOM staff, approvals |
| **PPRA / National Treasury** | Public procurement law (PPADA 2015, Regs 2020), AGPO | Tenders module |
| **NEMIS / KEMIS** | National learner and institution data; capitation is tied to verified records | NEMIS UPI, NEMIS CSV export |

## 2. School structure

- Senior School = **Grades 10, 11, 12** (about ages 15–18). It is the last tier of basic education.
- Schools are classed by how many pathways they offer: **Triple**, **Double** or **Single Pathway**.
- Categories: National, Extra-County, County, Sub-County, plus Private. Accommodation can be Boarding, Day or Mixed.

## 3. Placement into Grade 10

- Placement uses the **KJSEA** (Kenya Junior School Education Assessment) result, **weighted 60%**, plus **Junior School SBA**, **weighted 40%**.
- Learners choose pathway, subject combination and up to 12 schools (three choices of combination × four schools each).
- Learners keep their **KNEC Assessment Number** from Grade 3 onwards. Admission needs the stamped KJSEA result slip.

## 4. Curriculum (KICD)

Every learner takes **7 learning areas**: 4 compulsory core plus 3 pathway electives.

**Compulsory core**
1. English
2. Kiswahili *or* Kenyan Sign Language
3. Mathematics: **Core Maths** (required for STEM) or **Essential Maths** (other pathways)
4. Community Service Learning (CSL)

PE and Pastoral Programmes of Instruction (PPI) run alongside. ICT is used across all subjects.

**Pathways and tracks**

| Pathway | Tracks | Example learning areas |
| :--- | :--- | :--- |
| STEM | Pure Sciences | Biology, Chemistry, Physics |
| | Applied Sciences | Agriculture, Computer Science, Home Science, Aviation |
| | Technical & Engineering | Building Construction, Woodwork, Metalwork, Power Mechanics, Electricity, Drawing & Design, Media Tech, Marine & Fisheries |
| Social Sciences | Humanities | History & Citizenship, Geography, CRE/IRE/HRE |
| | Languages | Literature in English, Indigenous Languages, French, German, Arabic, Mandarin |
| | Business Studies | Business Studies, Economics |
| Arts & Sports Science | Arts | Fine Arts, Applied Arts, Music & Dance, Theatre & Film |
| | Sports Science | Sports & Recreation, Physiology & Coaching, Athletics |

**CSL**: 4 lessons a week, 40 minutes each. It has four strands: Citizenship, Life Skills, Action Research and Social Entrepreneurship. Evidence comes from portfolios, logbooks, reflective journals and exhibitions, with community partners and mentors involved.

## 5. Assessment and certification (KNEC)

**8-point achievement scale** (no A–E mean grades):

| Level | Score | Points |
| :--- | :--- | :--- |
| EE1 | 90–100% | 8 |
| EE2 | 75–89% | 7 |
| ME1 | 58–74% | 6 |
| ME2 | 41–57% | 5 |
| AE1 | 31–40% | 4 |
| AE2 | 21–30% | 3 |
| BE1 | 11–20% | 2 |
| BE2 | 1–10% | 1 |

**KCBE certification formula (15-15-70):** Grade 10 SBA = 15%, Grade 11 SBA = 15%, Grade 12 national summative = 70%.

- SBAs mix projects, practicals and written tasks. Teachers score them with KNEC rubrics and upload them to the KNEC CBA portal.
- Schools must keep portfolio evidence (photos, recordings, project files).
- Technical and vocational tracks can earn **dual certification**: the KCBE plus a vocational award.

## 6. Staffing

- **TSC staff:** Principal (the Accounting Officer), Deputy Principals, Senior Masters, HODs and teachers. Each has a TSC Number. They complete termly **TPAD** appraisals covering targets, lesson observations, CPD and KNEC CBA compliance.
- **BOM staff:** Bursar, procurement officer, lab technicians, matron, security and other support staff. They are on contracts and paid from the Support Staff Wages (SSW) votehead.

## 7. Finance

- **Free Day Secondary Education (FDSE) capitation** is about **KSh 22,244 per learner per year** (historical baseline; check the current figure). It is released in termly tranches (for example 50/30/20), based on NEMIS-verified enrolment.
- Day scholars pay no tuition. Boarding fees must stay within MoE-gazetted limits, and unauthorised levies are prohibited.
- Capitation must be spent by **votehead**: Tuition, Operations (EWC, LT&T, admin), RMI, Activity, Medical/SMASSE, SSW. Boarding (BES) is separate.

## 8. Procurement (PPADA 2015 / PPAD Regulations 2020)

Public schools are **procuring entities**. The Principal is the Accounting Officer.

1. **Annual procurement plan**, aligned with the approved budget.
2. **Requisition** from a user department, approved by the Principal.
3. **Method chosen by value:** Open Tender, Restricted, RFQ, Low Value, or Direct (Sec. 103, under strict conditions). Splitting contracts to dodge thresholds is illegal (Sec. 43).
4. An **ad-hoc evaluation committee** scores bids (technical and financial).
5. **Award**, then a **Local Purchase Order** (LPO, for goods) or **Local Service Order** (LSO, for services).
6. The **Inspection & Acceptance Committee (Sec. 48)** inspects the delivery and signs a certificate. **No payment without it.**
7. **Payment voucher** charged to the correct votehead.
8. **AGPO:** at least **30%** of procurement spend is reserved for Youth, Women and PWD-owned businesses holding valid AGPO certificates.
9. Supplier compliance: KRA PIN, valid Tax Compliance Certificate (TCC) and CR12. Notices go on PPIP (tenders.go.ke).
10. Asset disposal goes through a disposal committee: auction, tender, transfer or destruction.

## 9. How each rule is enforced in code

| Rule | Location |
| :--- | :--- |
| 4 core + 3 electives = 7; STEM requires Core Maths; electives must match the pathway | `app/core/helpers.rb` → `validate_subject_selection!` |
| KNEC 8-point scale | `app/core/helpers.rb` → `KNEC_SCALE`, `knec_grade_for_percentage` |
| 15-15-70 KCBE | `app/core/helpers.rb` → `compute_kcbe_15_15_70` |
| KJSEA 60 / JS SBA 40 placement composite | `app/modules/students.rb` |
| TSC staff need a TSC No.; BOM staff need a contract ref; TPAD is TSC-only | `app/modules/staff.rb` |
| Principal-only approval; AGPO-reserved tenders reject non-AGPO bidders; no payment without an accepted Sec. 48 certificate | `app/modules/tenders.rb` |
| AGPO 30% metric | `app/modules/dashboard.rb` → `compute_agpo_metrics` |
