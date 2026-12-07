-- CBC Senior School Management System (Kenya MoE / KICD / KNEC / TSC / PPADA 2015)
-- Initial Relational Schema (SQLite 3)

PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS schema_migrations (
  version TEXT PRIMARY KEY,
  applied_at TEXT NOT NULL DEFAULT (datetime('now'))
);

-- 1. INSTITUTION, GOVERNANCE & VOTEHEADS
CREATE TABLE IF NOT EXISTS school_profile (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  school_name TEXT NOT NULL,
  knec_centre_code TEXT NOT NULL,
  nemis_code TEXT NOT NULL,
  county TEXT NOT NULL,
  sub_county TEXT NOT NULL,
  school_category TEXT NOT NULL CHECK (school_category IN ('NATIONAL','EXTRA_COUNTY','COUNTY','SUB_COUNTY','PRIVATE')),
  accommodation_type TEXT NOT NULL CHECK (accommodation_type IN ('BOARDING','DAY','MIXED')),
  pathway_classification TEXT NOT NULL CHECK (pathway_classification IN ('TRIPLE','DOUBLE','SINGLE')),
  current_academic_year INTEGER NOT NULL,
  current_term INTEGER NOT NULL CHECK (current_term IN (1,2,3)),
  motto TEXT DEFAULT '',
  updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS bom_members (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  full_name TEXT NOT NULL,
  role_title TEXT NOT NULL,
  committee TEXT NOT NULL,
  phone TEXT NOT NULL,
  email TEXT DEFAULT '',
  term_start TEXT NOT NULL,
  term_end TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE','INACTIVE'))
);

CREATE TABLE IF NOT EXISTS voteheads (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  code TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  category TEXT NOT NULL CHECK (category IN ('CAPITATION','BOARDING','OPERATIONS','LOCAL')),
  annual_capitation_per_learner REAL NOT NULL DEFAULT 0,
  description TEXT DEFAULT ''
);

-- 2. KICD CURRICULUM: PATHWAYS, TRACKS & LEARNING AREAS
CREATE TABLE IF NOT EXISTS pathways (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  code TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  description TEXT DEFAULT '',
  enabled INTEGER NOT NULL DEFAULT 1
);

CREATE TABLE IF NOT EXISTS tracks (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  pathway_id INTEGER NOT NULL REFERENCES pathways(id) ON DELETE CASCADE,
  code TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  description TEXT DEFAULT ''
);

CREATE TABLE IF NOT EXISTS learning_areas (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  code TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  track_id INTEGER REFERENCES tracks(id) ON DELETE SET NULL,
  is_compulsory INTEGER NOT NULL DEFAULT 0,
  core_group TEXT NOT NULL CHECK (core_group IN ('ENGLISH','KISWAHILI_KSL','MATHEMATICS','CSL','PE_PPI','ELECTIVE')),
  math_tier TEXT NOT NULL DEFAULT 'NONE' CHECK (math_tier IN ('CORE','ESSENTIAL','NONE')),
  lessons_per_week INTEGER NOT NULL DEFAULT 4,
  is_technical_vocational INTEGER NOT NULL DEFAULT 0
);

-- 3. STAFF (TSC & BOM), USERS & TPAD
CREATE TABLE IF NOT EXISTS staff (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  staff_code TEXT NOT NULL UNIQUE,
  employment_type TEXT NOT NULL CHECK (employment_type IN ('TSC','BOM')),
  tsc_number TEXT DEFAULT '',
  contract_ref TEXT DEFAULT '',
  full_name TEXT NOT NULL,
  gender TEXT NOT NULL CHECK (gender IN ('M','F','OTHER')),
  phone TEXT NOT NULL,
  email TEXT DEFAULT '',
  role_title TEXT NOT NULL,
  department TEXT NOT NULL,
  primary_pathway_id INTEGER REFERENCES pathways(id) ON DELETE SET NULL,
  qualified_subjects TEXT DEFAULT '',
  weekly_lesson_load INTEGER NOT NULL DEFAULT 0,
  salary_votehead TEXT NOT NULL DEFAULT 'TSC_EXCHEQUER',
  contract_end_date TEXT DEFAULT '',
  status TEXT NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE','ON_LEAVE','EXITED')),
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS users (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  username TEXT NOT NULL UNIQUE,
  full_name TEXT NOT NULL,
  email TEXT DEFAULT '',
  role TEXT NOT NULL CHECK (role IN ('PRINCIPAL','DEPUTY_ACADEMICS','TEACHER','BURSAR','PROCUREMENT','BOM_CHAIR','ADMIN')),
  password_salt TEXT NOT NULL,
  password_hash TEXT NOT NULL,
  staff_id INTEGER REFERENCES staff(id) ON DELETE SET NULL,
  active INTEGER NOT NULL DEFAULT 1,
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS tpad_appraisals (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  staff_id INTEGER NOT NULL REFERENCES staff(id) ON DELETE CASCADE,
  academic_year INTEGER NOT NULL,
  term INTEGER NOT NULL CHECK (term IN (1,2,3)),
  lesson_observations_count INTEGER NOT NULL DEFAULT 0,
  cpd_hours REAL NOT NULL DEFAULT 0,
  targets_met_score REAL NOT NULL DEFAULT 0,
  appraisal_rating TEXT NOT NULL DEFAULT 'MEETING_EXPECTATIONS',
  knec_cba_compliance INTEGER NOT NULL DEFAULT 1,
  status TEXT NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING','SELF_ASSESSED','OBSERVED','SUBMITTED_TSC')),
  appraiser_remarks TEXT DEFAULT '',
  updated_at TEXT NOT NULL DEFAULT (datetime('now')),
  UNIQUE(staff_id, academic_year, term)
);

CREATE TABLE IF NOT EXISTS staff_leaves (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  staff_id INTEGER NOT NULL REFERENCES staff(id) ON DELETE CASCADE,
  leave_type TEXT NOT NULL CHECK (leave_type IN ('ANNUAL','SICK','MATERNITY','PATERNITY','STUDY','COMPASSIONATE')),
  start_date TEXT NOT NULL,
  end_date TEXT NOT NULL,
  days_requested INTEGER NOT NULL,
  reason TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'PENDING' CHECK (status IN ('PENDING','APPROVED','REJECTED')),
  approved_by TEXT DEFAULT '',
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

-- 4. STUDENTS, PLACEMENT, SUBJECT ENROLLMENT & FEES
CREATE TABLE IF NOT EXISTS students (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  admission_no TEXT NOT NULL UNIQUE,
  knec_assessment_no TEXT NOT NULL UNIQUE,
  nemis_upi TEXT NOT NULL UNIQUE,
  full_name TEXT NOT NULL,
  gender TEXT NOT NULL CHECK (gender IN ('M','F','OTHER')),
  dob TEXT NOT NULL,
  grade INTEGER NOT NULL CHECK (grade IN (10,11,12)),
  stream TEXT NOT NULL,
  boarding_status TEXT NOT NULL CHECK (boarding_status IN ('BOARDER','DAY')),
  pathway_id INTEGER NOT NULL REFERENCES pathways(id),
  track_id INTEGER NOT NULL REFERENCES tracks(id),
  kjsea_score REAL NOT NULL DEFAULT 0,
  js_sba_score REAL NOT NULL DEFAULT 0,
  placement_composite REAL NOT NULL DEFAULT 0,
  kjsea_report_verified INTEGER NOT NULL DEFAULT 1,
  guardian_name TEXT NOT NULL,
  guardian_phone TEXT NOT NULL,
  special_needs TEXT DEFAULT 'None',
  capitation_eligible INTEGER NOT NULL DEFAULT 1,
  status TEXT NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE','TRANSFERRED','GRADUATED')),
  admitted_year INTEGER NOT NULL,
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS student_subjects (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  student_id INTEGER NOT NULL REFERENCES students(id) ON DELETE CASCADE,
  learning_area_id INTEGER NOT NULL REFERENCES learning_areas(id) ON DELETE CASCADE,
  subject_role TEXT NOT NULL CHECK (subject_role IN ('CORE','ELECTIVE')),
  enrolled_at TEXT NOT NULL DEFAULT (datetime('now')),
  UNIQUE(student_id, learning_area_id)
);

CREATE TABLE IF NOT EXISTS capitation_tranches (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  academic_year INTEGER NOT NULL,
  term INTEGER NOT NULL CHECK (term IN (1,2,3)),
  tranche_label TEXT NOT NULL,
  percentage_split REAL NOT NULL,
  expected_learners INTEGER NOT NULL,
  amount_disbursed REAL NOT NULL,
  disbursed_date TEXT NOT NULL,
  reference_no TEXT NOT NULL,
  status TEXT NOT NULL DEFAULT 'RECEIVED' CHECK (status IN ('EXPECTED','RECEIVED'))
);

CREATE TABLE IF NOT EXISTS student_fee_ledgers (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  student_id INTEGER NOT NULL REFERENCES students(id) ON DELETE CASCADE,
  academic_year INTEGER NOT NULL,
  term INTEGER NOT NULL CHECK (term IN (1,2,3)),
  votehead_id INTEGER NOT NULL REFERENCES voteheads(id),
  billed_amount REAL NOT NULL DEFAULT 0,
  capitation_credited REAL NOT NULL DEFAULT 0,
  paid_amount REAL NOT NULL DEFAULT 0,
  receipt_no TEXT DEFAULT '',
  payment_method TEXT DEFAULT 'BANK',
  payment_date TEXT DEFAULT '',
  notes TEXT DEFAULT '',
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

-- 5. KNEC CBA ASSESSMENTS, 15-15-70 & CSL LOGBOOKS
CREATE TABLE IF NOT EXISTS assessments (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  grade INTEGER NOT NULL CHECK (grade IN (10,11,12)),
  term INTEGER NOT NULL CHECK (term IN (1,2,3)),
  academic_year INTEGER NOT NULL,
  learning_area_id INTEGER NOT NULL REFERENCES learning_areas(id),
  assessment_type TEXT NOT NULL CHECK (assessment_type IN ('SBA_PROJECT','SBA_PRACTICAL','SBA_WRITTEN','SUMMATIVE')),
  weight_percent REAL NOT NULL DEFAULT 15,
  max_score REAL NOT NULL DEFAULT 100,
  knec_tool_code TEXT DEFAULT '',
  created_by_staff_id INTEGER REFERENCES staff(id),
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS assessment_scores (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  assessment_id INTEGER NOT NULL REFERENCES assessments(id) ON DELETE CASCADE,
  student_id INTEGER NOT NULL REFERENCES students(id) ON DELETE CASCADE,
  raw_score REAL NOT NULL,
  percentage REAL NOT NULL,
  performance_level TEXT NOT NULL CHECK (performance_level IN ('EE1','EE2','ME1','ME2','AE1','AE2','BE1','BE2')),
  achievement_points INTEGER NOT NULL CHECK (achievement_points BETWEEN 1 AND 8),
  teacher_remarks TEXT DEFAULT '',
  portfolio_evidence_ref TEXT DEFAULT '',
  knec_uploaded INTEGER NOT NULL DEFAULT 0,
  recorded_by_user_id INTEGER REFERENCES users(id),
  recorded_at TEXT NOT NULL DEFAULT (datetime('now')),
  UNIQUE(assessment_id, student_id)
);

CREATE TABLE IF NOT EXISTS csl_logbooks (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  student_id INTEGER NOT NULL REFERENCES students(id) ON DELETE CASCADE,
  grade INTEGER NOT NULL CHECK (grade IN (10,11,12)),
  term INTEGER NOT NULL CHECK (term IN (1,2,3)),
  strand TEXT NOT NULL CHECK (strand IN ('CITIZENSHIP','LIFE_SKILLS','ACTION_RESEARCH','SOCIAL_ENTREPRENEURSHIP')),
  project_title TEXT NOT NULL,
  community_partner TEXT NOT NULL,
  hours_logged REAL NOT NULL DEFAULT 0,
  reflection_summary TEXT DEFAULT '',
  mentor_name TEXT DEFAULT '',
  mentor_signed INTEGER NOT NULL DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'DRAFT' CHECK (status IN ('DRAFT','SUBMITTED','VERIFIED','EXHIBITED')),
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

-- 6. PROCUREMENT & TENDERS (PPADA 2015, PPAD REGS 2020, AGPO 30%)
CREATE TABLE IF NOT EXISTS procurement_plans (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  financial_year TEXT NOT NULL,
  item_description TEXT NOT NULL,
  votehead_id INTEGER NOT NULL REFERENCES voteheads(id),
  procurement_method TEXT NOT NULL CHECK (procurement_method IN ('OPEN_TENDER','RESTRICTED','RFQ','LOW_VALUE','DIRECT')),
  estimated_budget REAL NOT NULL,
  quarter TEXT NOT NULL CHECK (quarter IN ('Q1','Q2','Q3','Q4')),
  agpo_reserved INTEGER NOT NULL DEFAULT 0,
  agpo_category TEXT NOT NULL DEFAULT 'NONE' CHECK (agpo_category IN ('NONE','YOUTH','WOMEN','PWD')),
  status TEXT NOT NULL DEFAULT 'PLANNED' CHECK (status IN ('PLANNED','IN_PROGRESS','COMPLETED'))
);

CREATE TABLE IF NOT EXISTS suppliers (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  company_name TEXT NOT NULL,
  kra_pin TEXT NOT NULL UNIQUE,
  tcc_number TEXT NOT NULL,
  tcc_expiry TEXT NOT NULL,
  cr12_reg_no TEXT DEFAULT '',
  agpo_category TEXT NOT NULL DEFAULT 'NONE' CHECK (agpo_category IN ('NONE','YOUTH','WOMEN','PWD')),
  agpo_cert_no TEXT DEFAULT '',
  agpo_expiry TEXT DEFAULT '',
  category_supplied TEXT NOT NULL,
  contact_person TEXT NOT NULL,
  phone TEXT NOT NULL,
  email TEXT DEFAULT '',
  status TEXT NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE','SUSPENDED')),
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS tenders (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  tender_ref TEXT NOT NULL UNIQUE,
  title TEXT NOT NULL,
  description TEXT NOT NULL,
  plan_id INTEGER REFERENCES procurement_plans(id) ON DELETE SET NULL,
  votehead_id INTEGER NOT NULL REFERENCES voteheads(id),
  procurement_method TEXT NOT NULL CHECK (procurement_method IN ('OPEN_TENDER','RESTRICTED','RFQ','LOW_VALUE','DIRECT')),
  estimated_value REAL NOT NULL,
  requesting_department TEXT NOT NULL,
  requested_by_user_id INTEGER REFERENCES users(id),
  agpo_reserved INTEGER NOT NULL DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'REQUISITION' CHECK (status IN ('REQUISITION','PRINCIPAL_APPROVED','FLOATED','EVALUATION','AWARDED','LPO_ISSUED','INSPECTED','PAID','CANCELLED')),
  principal_approved_by INTEGER REFERENCES users(id),
  principal_approved_at TEXT DEFAULT '',
  evaluation_committee TEXT DEFAULT '',
  ppip_published INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS tender_bids (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  tender_id INTEGER NOT NULL REFERENCES tenders(id) ON DELETE CASCADE,
  supplier_id INTEGER NOT NULL REFERENCES suppliers(id),
  quoted_amount REAL NOT NULL,
  technical_score REAL NOT NULL DEFAULT 0,
  financial_score REAL NOT NULL DEFAULT 0,
  total_score REAL NOT NULL DEFAULT 0,
  compliant_docs INTEGER NOT NULL DEFAULT 1,
  is_winner INTEGER NOT NULL DEFAULT 0,
  evaluation_notes TEXT DEFAULT '',
  UNIQUE(tender_id, supplier_id)
);

CREATE TABLE IF NOT EXISTS purchase_orders (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  lpo_number TEXT NOT NULL UNIQUE,
  order_type TEXT NOT NULL CHECK (order_type IN ('LPO','LSO')),
  tender_id INTEGER NOT NULL UNIQUE REFERENCES tenders(id) ON DELETE CASCADE,
  supplier_id INTEGER NOT NULL REFERENCES suppliers(id),
  total_amount REAL NOT NULL,
  issued_date TEXT NOT NULL,
  expected_delivery_date TEXT NOT NULL,
  issued_by_user_id INTEGER REFERENCES users(id),
  status TEXT NOT NULL DEFAULT 'ISSUED' CHECK (status IN ('ISSUED','DELIVERED','ACCEPTED','PAID'))
);

CREATE TABLE IF NOT EXISTS inspection_certificates (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  cert_number TEXT NOT NULL UNIQUE,
  purchase_order_id INTEGER NOT NULL UNIQUE REFERENCES purchase_orders(id) ON DELETE CASCADE,
  tender_id INTEGER NOT NULL REFERENCES tenders(id),
  inspection_date TEXT NOT NULL,
  committee_chair TEXT NOT NULL,
  committee_members TEXT NOT NULL,
  outcome TEXT NOT NULL CHECK (outcome IN ('ACCEPTED','PARTIAL','REJECTED')),
  quality_remarks TEXT NOT NULL,
  signed_by_user_id INTEGER REFERENCES users(id),
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS tender_payments (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  payment_voucher_no TEXT NOT NULL UNIQUE,
  purchase_order_id INTEGER NOT NULL UNIQUE REFERENCES purchase_orders(id),
  inspection_certificate_id INTEGER NOT NULL REFERENCES inspection_certificates(id),
  votehead_id INTEGER NOT NULL REFERENCES voteheads(id),
  amount_paid REAL NOT NULL,
  payment_date TEXT NOT NULL,
  payment_method TEXT NOT NULL DEFAULT 'EFT',
  authorized_by_user_id INTEGER REFERENCES users(id),
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS asset_disposals (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  asset_tag TEXT NOT NULL UNIQUE,
  item_name TEXT NOT NULL,
  department TEXT NOT NULL,
  condition_grade TEXT NOT NULL,
  disposal_method TEXT NOT NULL CHECK (disposal_method IN ('PUBLIC_AUCTION','TENDER','TRANSFER','DESTRUCTION')),
  reserve_price REAL NOT NULL DEFAULT 0,
  realized_amount REAL NOT NULL DEFAULT 0,
  disposal_committee_min TEXT DEFAULT '',
  status TEXT NOT NULL DEFAULT 'BOARDED' CHECK (status IN ('BOARDED','APPROVED','DISPOSED')),
  disposal_date TEXT DEFAULT ''
);

-- 7. EXTENSIBLE MODULE REGISTRY & AUDIT LOGS
CREATE TABLE IF NOT EXISTS system_modules (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  module_key TEXT NOT NULL UNIQUE,
  title TEXT NOT NULL,
  category TEXT NOT NULL CHECK (category IN ('CORE','FUTURE_EXTENSION')),
  description TEXT NOT NULL,
  enabled INTEGER NOT NULL DEFAULT 1,
  version TEXT NOT NULL DEFAULT '1.0.0',
  config_json TEXT NOT NULL DEFAULT '{}',
  route_path TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS audit_logs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  user_id INTEGER,
  username TEXT NOT NULL,
  action TEXT NOT NULL,
  entity_type TEXT NOT NULL,
  entity_id TEXT DEFAULT '',
  details TEXT DEFAULT '',
  created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_students_pathway ON students(pathway_id, grade);
CREATE INDEX IF NOT EXISTS idx_scores_student ON assessment_scores(student_id);
CREATE INDEX IF NOT EXISTS idx_tenders_status ON tenders(status);
CREATE INDEX IF NOT EXISTS idx_tpad_staff ON tpad_appraisals(staff_id, academic_year, term);
