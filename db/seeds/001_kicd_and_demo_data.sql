-- Seed Data: Official KICD Senior School Matrix, MoE Voteheads, KNEC Scale, Staff, Students & PPADA Tenders
PRAGMA foreign_keys = ON;

-- 1. SCHOOL PROFILE
INSERT OR IGNORE INTO school_profile (
  id, school_name, knec_centre_code, nemis_code, county, sub_county,
  school_category, accommodation_type, pathway_classification,
  current_academic_year, current_term, motto
) VALUES (
  1, 'Mwangaza National Senior School', '40201105', 'NM-047-1092',
  'Nairobi', 'Westlands', 'NATIONAL', 'MIXED', 'TRIPLE',
  2026, 1, 'Competence, Integrity and Service'
);

-- 2. BOARD OF MANAGEMENT (BOM)
INSERT OR IGNORE INTO bom_members (id, full_name, role_title, committee, phone, email, term_start, term_end, status) VALUES
(1, 'Eng. Bernard Njoroge Karanja', 'BOM Chairperson', 'Executive & Infrastructure', '+254712340101', 'chair.bom@mwangaza.sc.ke', '2025-01-15', '2028-01-14', 'ACTIVE'),
(2, 'Dr. Grace Wanjiku Kamau', 'Principal (BOM Secretary Ex-Officio)', 'All Committees', '+254722110202', 'principal@mwangaza.sc.ke', '2025-01-15', '2028-01-14', 'ACTIVE'),
(3, 'Prof. Beatrice Akinyi Oloo', 'Academic & CBC Standards Rep', 'Academic & Quality Assurance', '+254733450303', 'b.oloo@uonbi.ac.ke', '2025-01-15', '2028-01-14', 'ACTIVE'),
(4, 'CPA Josephat Kipchirchir Bett', 'Finance & Audit Rep', 'Finance & Procurement', '+254720998404', 'j.bett@icpak.com', '2025-01-15', '2028-01-14', 'ACTIVE'),
(5, 'Ms. Esther Muthoni Mwangi', 'Parents Association (PA) Chair', 'Welfare & Discipline', '+254711223505', 'pa.chair@mwangaza.sc.ke', '2025-01-15', '2028-01-14', 'ACTIVE');

-- 3. MINISTRY OF EDUCATION STANDARD VOTEHEADS
INSERT OR IGNORE INTO voteheads (id, code, name, category, annual_capitation_per_learner, description) VALUES
(1, 'TUITION', 'Tuition & Learning Materials', 'CAPITATION', 4144, 'Textbooks, exercise books, lab reagents, ICT & technical learning consumables'),
(2, 'OPERATIONS_EWC', 'Operations (EWC, LT&T, Admin)', 'OPERATIONS', 7600, 'Electricity, Water & Conservancy, Local Transport & Travel, Postage & Admin'),
(3, 'RMI', 'Repairs, Maintenance & Improvement', 'CAPITATION', 3500, 'Upkeep of classrooms, workshops, labs, sanitation & physical infrastructure'),
(4, 'ACTIVITY', 'Co-Curricular & Sports Activities', 'CAPITATION', 1500, 'Athletics, ball games, drama, music festivals & CBC exhibitions'),
(5, 'MEDICAL_SMASSE', 'Medical Insurance (GPA) & SMASSE', 'CAPITATION', 2200, 'Learner accident cover and Strengthening of Maths & Science Education'),
(6, 'SSW', 'Support Staff Wages (BOM)', 'CAPITATION', 3300, 'Remuneration of BOM-contracted non-teaching support staff'),
(7, 'BOARDING', 'Boarding, Equipment & Stores (BES)', 'BOARDING', 0, 'Authorized parent boarding fee for meals, dormitory upkeep & catering');

-- 4. KICD SENIOR SCHOOL PATHWAYS & TRACKS
INSERT OR IGNORE INTO pathways (id, code, name, description, enabled) VALUES
(1, 'STEM', 'Science, Technology, Engineering & Mathematics', 'For learners inclined toward scientific research, applied sciences, engineering & computing.', 1),
(2, 'SOCIAL_SCIENCES', 'Social Sciences', 'For learners inclined toward humanities, languages, literature, governance & business.', 1),
(3, 'ARTS_SPORTS', 'Arts & Sports Science', 'For learners gifted in visual arts, performing arts, media and athletic performance.', 1);

INSERT OR IGNORE INTO tracks (id, pathway_id, code, name, description) VALUES
(1, 1, 'PURE_SCIENCES', 'Pure Sciences', 'Biology, Chemistry, Physics & Core Mathematics'),
(2, 1, 'APPLIED_SCIENCES', 'Applied Sciences', 'Agriculture, Computer Science, Home Science, Aviation & General Science'),
(3, 1, 'TECH_ENGINEERING', 'Technical & Engineering', 'Building Construction, Woodwork, Metalwork, Power Mechanics, Electricity, Drawing & Design'),
(4, 2, 'HUMANITIES', 'Humanities & Social Studies', 'History & Citizenship, Geography, CRE/IRE/HRE'),
(5, 2, 'LANGUAGES', 'Languages & Literature', 'Literature in English, Indigenous & Foreign Languages'),
(6, 2, 'BUSINESS_STUDIES', 'Business Studies', 'Business Studies, Economics & Commerce'),
(7, 3, 'ARTS', 'Visual & Performing Arts', 'Fine Arts, Applied Arts, Music & Dance, Theatre & Film'),
(8, 3, 'SPORTS_SCIENCE', 'Sports Science', 'Sports & Recreation, Advanced PE, Athletics & Physiology');

-- 5. KICD LEARNING AREAS (COMPULSORY + PATHWAY ELECTIVES)
INSERT OR IGNORE INTO learning_areas (id, code, name, track_id, is_compulsory, core_group, math_tier, lessons_per_week, is_technical_vocational) VALUES
-- Compulsory Core (Every learner takes 4)
(1,  'ENG',       'English',                         NULL, 1, 'ENGLISH',       'NONE',      5, 0),
(2,  'KIS',       'Kiswahili',                       NULL, 1, 'KISWAHILI_KSL', 'NONE',      4, 0),
(3,  'KSL',       'Kenyan Sign Language (KSL)',      NULL, 1, 'KISWAHILI_KSL', 'NONE',      4, 0),
(4,  'MAT_CORE',  'Core Mathematics',                NULL, 1, 'MATHEMATICS',   'CORE',      5, 0),
(5,  'MAT_ESS',   'Essential Mathematics',           NULL, 1, 'MATHEMATICS',   'ESSENTIAL', 4, 0),
(6,  'CSL',       'Community Service Learning (CSL)',NULL, 1, 'CSL',           'NONE',      4, 0),
(7,  'PE_CORE',   'Physical Education & PPI',        NULL, 0, 'PE_PPI',        'NONE',      2, 0),
-- STEM: Pure Sciences
(8,  'BIO',       'Biology',                         1, 0, 'ELECTIVE', 'NONE', 4, 0),
(9,  'CHEM',      'Chemistry',                       1, 0, 'ELECTIVE', 'NONE', 4, 0),
(10, 'PHY',       'Physics',                         1, 0, 'ELECTIVE', 'NONE', 4, 0),
-- STEM: Applied Sciences
(11, 'AGRI',      'Agriculture',                     2, 0, 'ELECTIVE', 'NONE', 4, 0),
(12, 'COMP',      'Computer Science',                2, 0, 'ELECTIVE', 'NONE', 4, 0),
(13, 'HOM',       'Home Science',                    2, 0, 'ELECTIVE', 'NONE', 4, 0),
(14, 'AVI',       'Aviation Technology',             2, 0, 'ELECTIVE', 'NONE', 4, 1),
(15, 'GENSCI',    'General Science',                 2, 0, 'ELECTIVE', 'NONE', 4, 0),
-- STEM: Technical & Engineering
(16, 'BLD',       'Building Construction',           3, 0, 'ELECTIVE', 'NONE', 4, 1),
(17, 'WOOD',      'Woodwork',                        3, 0, 'ELECTIVE', 'NONE', 4, 1),
(18, 'METAL',     'Metalwork',                       3, 0, 'ELECTIVE', 'NONE', 4, 1),
(19, 'PWR',       'Power Mechanics',                 3, 0, 'ELECTIVE', 'NONE', 4, 1),
(20, 'ELEC',      'Electricity & Electronics',       3, 0, 'ELECTIVE', 'NONE', 4, 1),
(21, 'DRW',       'Drawing & Design',                3, 0, 'ELECTIVE', 'NONE', 4, 1),
(22, 'MEDIA',     'Media Technology',                3, 0, 'ELECTIVE', 'NONE', 4, 1),
(23, 'MARINE',    'Marine & Fisheries Technology',   3, 0, 'ELECTIVE', 'NONE', 4, 1),
-- Social Sciences: Humanities
(24, 'HIST',      'History & Citizenship',           4, 0, 'ELECTIVE', 'NONE', 4, 0),
(25, 'GEOG',      'Geography',                       4, 0, 'ELECTIVE', 'NONE', 4, 0),
(26, 'CRE',       'Christian Religious Education',   4, 0, 'ELECTIVE', 'NONE', 4, 0),
(27, 'IRE',       'Islamic Religious Education',     4, 0, 'ELECTIVE', 'NONE', 4, 0),
(28, 'HRE',       'Hindu Religious Education',       4, 0, 'ELECTIVE', 'NONE', 4, 0),
-- Social Sciences: Languages
(29, 'LIT_ENG',   'Literature in English',           5, 0, 'ELECTIVE', 'NONE', 4, 0),
(30, 'IND_LANG',  'Indigenous Languages',            5, 0, 'ELECTIVE', 'NONE', 4, 0),
(31, 'FRE',       'French',                          5, 0, 'ELECTIVE', 'NONE', 4, 0),
(32, 'GER',       'German',                          5, 0, 'ELECTIVE', 'NONE', 4, 0),
(33, 'ARA',       'Arabic',                          5, 0, 'ELECTIVE', 'NONE', 4, 0),
(34, 'MAN',       'Mandarin',                        5, 0, 'ELECTIVE', 'NONE', 4, 0),
-- Social Sciences: Business Studies
(35, 'BUS',       'Business Studies',                6, 0, 'ELECTIVE', 'NONE', 4, 0),
(36, 'ECON',      'Economics & Commerce',            6, 0, 'ELECTIVE', 'NONE', 4, 0),
-- Arts & Sports Science: Arts
(37, 'FINE_ART',  'Fine Arts',                       7, 0, 'ELECTIVE', 'NONE', 4, 0),
(38, 'APP_ART',   'Applied Arts & Crafts',           7, 0, 'ELECTIVE', 'NONE', 4, 1),
(39, 'MUSIC',     'Music & Dance',                   7, 0, 'ELECTIVE', 'NONE', 4, 0),
(40, 'THEATRE',   'Theatre & Film',                  7, 0, 'ELECTIVE', 'NONE', 4, 0),
-- Arts & Sports Science: Sports Science
(41, 'SPORTS_REC','Sports & Recreation',             8, 0, 'ELECTIVE', 'NONE', 4, 0),
(42, 'ADV_PE',    'Sports Physiology & Coaching',    8, 0, 'ELECTIVE', 'NONE', 4, 0),
(43, 'ATHLETICS', 'Athletics & Ball Games',          8, 0, 'ELECTIVE', 'NONE', 4, 0);

-- 6. STAFF (TSC & BOM)
INSERT OR IGNORE INTO staff (
  id, staff_code, employment_type, tsc_number, contract_ref, full_name, gender, phone, email,
  role_title, department, primary_pathway_id, qualified_subjects, weekly_lesson_load, salary_votehead, contract_end_date, status
) VALUES
(1, 'STF-001', 'TSC', 'TSC-418920', '', 'Dr. Grace Wanjiku Kamau', 'F', '+254722110202', 'principal@mwangaza.sc.ke',
 'Principal (Accounting Officer)', 'Administration', 1, 'Biology, Chemistry', 6, 'TSC_EXCHEQUER', '', 'ACTIVE'),
(2, 'STF-002', 'TSC', 'TSC-503314', '', 'Mr. Peter Otieno Odhiambo', 'M', '+254721445112', 'deputy@mwangaza.sc.ke',
 'Deputy Principal (Academics)', 'Academics', 1, 'Core Mathematics, Physics', 12, 'TSC_EXCHEQUER', '', 'ACTIVE'),
(3, 'STF-003', 'TSC', 'TSC-612048', '', 'Mr. David Kiprop Kosgei', 'M', '+254713882340', 'dkosgei@mwangaza.sc.ke',
 'Senior Master (STEM)', 'STEM', 1, 'Physics, Computer Science, Core Mathematics', 24, 'TSC_EXCHEQUER', '', 'ACTIVE'),
(4, 'STF-004', 'TSC', 'TSC-689112', '', 'Ms. Amina Hassan Omar', 'F', '+254724991822', 'aomar@mwangaza.sc.ke',
 'Head of Department (Social Sciences)', 'Social Sciences', 2, 'History & Citizenship, Kiswahili, CSL', 24, 'TSC_EXCHEQUER', '', 'ACTIVE'),
(5, 'STF-005', 'TSC', 'TSC-701554', '', 'Mr. Kelvin Mutisya Wambua', 'M', '+254718332901', 'kwambua@mwangaza.sc.ke',
 'Subject Teacher (Arts & Sports)', 'Arts & Sports Science', 3, 'Fine Arts, Sports & Recreation, CSL', 22, 'TSC_EXCHEQUER', '', 'ACTIVE'),
(6, 'STF-006', 'BOM', '', 'BOM-FIN-2025-01', 'CPA Samuel Mutua Kioko', 'M', '+254722670911', 'bursar@mwangaza.sc.ke',
 'School Bursar / Accountant', 'Finance & Accounts', NULL, '', 0, 'SSW', '2027-12-31', 'ACTIVE'),
(7, 'STF-007', 'BOM', '', 'BOM-PROC-2025-02', 'Ms. Faith Chebet Ngeno', 'F', '+254715772341', 'procurement@mwangaza.sc.ke',
 'Procurement Officer', 'Procurement Unit', NULL, '', 0, 'SSW', '2027-12-31', 'ACTIVE'),
(8, 'STF-008', 'BOM', '', 'BOM-LAB-2025-03', 'Mr. Brian Mwangi Kariuki', 'M', '+254719220118', 'labtech@mwangaza.sc.ke',
 'Senior Laboratory Technician', 'STEM Laboratories', 1, '', 0, 'SSW', '2026-12-31', 'ACTIVE');

-- 7. TPAD APPRAISALS (TSC TEACHERS)
INSERT OR IGNORE INTO tpad_appraisals (id, staff_id, academic_year, term, lesson_observations_count, cpd_hours, targets_met_score, appraisal_rating, knec_cba_compliance, status, appraiser_remarks) VALUES
(1, 1, 2026, 1, 2, 14.0, 92.0, 'EXCEEDING_EXPECTATIONS', 1, 'SUBMITTED_TSC', 'Institutional leadership & PPADA oversight exemplary'),
(2, 2, 2026, 1, 3, 12.0, 88.5, 'EXCEEDING_EXPECTATIONS', 1, 'SUBMITTED_TSC', 'Effective CBC Grade 10 timetable & SBA moderation'),
(3, 3, 2026, 1, 2, 10.0, 81.0, 'MEETING_EXPECTATIONS', 1, 'OBSERVED', 'STEM practical rubrics well documented'),
(4, 4, 2026, 1, 2, 8.5, 78.0, 'MEETING_EXPECTATIONS', 1, 'OBSERVED', 'CSL community linkages active'),
(5, 5, 2026, 1, 1, 6.0, 72.0, 'MEETING_EXPECTATIONS', 1, 'SELF_ASSESSED', 'Awaiting second lesson observation by Deputy');

INSERT OR IGNORE INTO staff_leaves (id, staff_id, leave_type, start_date, end_date, days_requested, reason, status, approved_by) VALUES
(1, 8, 'ANNUAL', '2026-04-14', '2026-04-18', 5, 'April holiday rest leave', 'APPROVED', 'Dr. Grace Wanjiku Kamau'),
(2, 5, 'STUDY', '2026-05-04', '2026-05-08', 5, 'KICD Arts & Sports national coaching workshop', 'PENDING', '');

-- 8. SAMPLE STUDENTS ACROSS GRADES 10, 11, 12 & ALL 3 PATHWAYS
INSERT OR IGNORE INTO students (
  id, admission_no, knec_assessment_no, nemis_upi, full_name, gender, dob, grade, stream, boarding_status,
  pathway_id, track_id, kjsea_score, js_sba_score, placement_composite, kjsea_report_verified,
  guardian_name, guardian_phone, special_needs, capitation_eligible, status, admitted_year
) VALUES
(1, 'ADM-2026-001', 'KNEC-G3-2019-440112', 'UPI-KE-9011201', 'Wanjiru Grace Muthoni', 'F', '2010-04-12', 10, '10 North', 'BOARDER', 1, 1, 84.0, 86.0, 84.8, 1, 'Mary Muthoni', '+254722301100', 'None', 1, 'ACTIVE', 2026),
(2, 'ADM-2026-002', 'KNEC-G3-2019-440119', 'UPI-KE-9011202', 'Kipchoge Brian Kipruto', 'M', '2010-06-21', 10, '10 East', 'BOARDER', 1, 2, 78.5, 80.0, 79.1, 1, 'Daniel Kipruto', '+254723402200', 'None', 1, 'ACTIVE', 2026),
(3, 'ADM-2026-003', 'KNEC-G3-2019-440125', 'UPI-KE-9011203', 'Achieng Faith Otieno', 'F', '2010-02-09', 10, '10 South', 'DAY', 2, 4, 74.0, 76.0, 74.8, 1, 'Jane Otieno', '+254711503300', 'None', 1, 'ACTIVE', 2026),
(4, 'ADM-2026-004', 'KNEC-G3-2019-440133', 'UPI-KE-9011204', 'Hassan Abdi Mohamed', 'M', '2010-08-15', 10, '10 West', 'DAY', 2, 6, 71.0, 75.0, 72.6, 1, 'Abdi Mohamed', '+254720604400', 'None', 1, 'ACTIVE', 2026),
(5, 'ADM-2026-005', 'KNEC-G3-2019-440141', 'UPI-KE-9011205', 'Chebet Sharon Cherono', 'F', '2010-01-30', 10, '10 Central', 'BOARDER', 3, 7, 76.0, 82.0, 78.4, 1, 'Esther Cherono', '+254725705500', 'None', 1, 'ACTIVE', 2026),
(6, 'ADM-2025-014', 'KNEC-G3-2018-330201', 'UPI-KE-8012301', 'Mwangi Victor Ndirangu', 'M', '2009-05-19', 11, '11 North', 'BOARDER', 1, 3, 81.0, 79.0, 80.2, 1, 'Peter Ndirangu', '+254726806600', 'None', 1, 'ACTIVE', 2025),
(7, 'ADM-2025-019', 'KNEC-G3-2018-330218', 'UPI-KE-8012302', 'Nyambura Faith Wambui', 'F', '2009-09-03', 11, '11 South', 'DAY', 3, 8, 72.0, 78.0, 74.4, 1, 'Rose Wambui', '+254714907700', 'None', 1, 'ACTIVE', 2025),
(8, 'ADM-2024-007', 'KNEC-G3-2017-220108', 'UPI-KE-7013401', 'Ochieng Collins Omondi', 'M', '2008-03-27', 12, '12 North', 'BOARDER', 1, 1, 86.0, 84.0, 85.2, 1, 'George Omondi', '+254728108800', 'None', 1, 'ACTIVE', 2024);

-- Enroll each student in 7 valid KICD subjects (4 Compulsory Core + 3 Pathway Electives)
INSERT OR IGNORE INTO student_subjects (student_id, learning_area_id, subject_role) VALUES
-- Student 1 (STEM Pure Sciences): ENG, KIS, MAT_CORE, CSL + BIO, CHEM, PHY
(1,1,'CORE'),(1,2,'CORE'),(1,4,'CORE'),(1,6,'CORE'),(1,8,'ELECTIVE'),(1,9,'ELECTIVE'),(1,10,'ELECTIVE'),
-- Student 2 (STEM Applied Sciences): ENG, KIS, MAT_CORE, CSL + AGRI, COMP, PHY
(2,1,'CORE'),(2,2,'CORE'),(2,4,'CORE'),(2,6,'CORE'),(2,11,'ELECTIVE'),(2,12,'ELECTIVE'),(2,10,'ELECTIVE'),
-- Student 3 (Social Sciences Humanities): ENG, KIS, MAT_ESS, CSL + HIST, GEOG, CRE
(3,1,'CORE'),(3,2,'CORE'),(3,5,'CORE'),(3,6,'CORE'),(3,24,'ELECTIVE'),(3,25,'ELECTIVE'),(3,26,'ELECTIVE'),
-- Student 4 (Social Sciences Business): ENG, KIS, MAT_ESS, CSL + BUS, ECON, GEOG
(4,1,'CORE'),(4,2,'CORE'),(4,5,'CORE'),(4,6,'CORE'),(4,35,'ELECTIVE'),(4,36,'ELECTIVE'),(4,25,'ELECTIVE'),
-- Student 5 (Arts & Sports - Arts): ENG, KIS, MAT_ESS, CSL + FINE_ART, MUSIC, THEATRE
(5,1,'CORE'),(5,2,'CORE'),(5,5,'CORE'),(5,6,'CORE'),(5,37,'ELECTIVE'),(5,39,'ELECTIVE'),(5,40,'ELECTIVE'),
-- Student 6 (STEM Tech & Eng): ENG, KIS, MAT_CORE, CSL + BLD, DRW, ELEC
(6,1,'CORE'),(6,2,'CORE'),(6,4,'CORE'),(6,6,'CORE'),(6,16,'ELECTIVE'),(6,21,'ELECTIVE'),(6,20,'ELECTIVE'),
-- Student 7 (Arts & Sports - Sports): ENG, KIS, MAT_ESS, CSL + SPORTS_REC, ADV_PE, ATHLETICS
(7,1,'CORE'),(7,2,'CORE'),(7,5,'CORE'),(7,6,'CORE'),(7,41,'ELECTIVE'),(7,42,'ELECTIVE'),(7,43,'ELECTIVE'),
-- Student 8 (Grade 12 STEM Pure Sciences): ENG, KIS, MAT_CORE, CSL + BIO, CHEM, PHY
(8,1,'CORE'),(8,2,'CORE'),(8,4,'CORE'),(8,6,'CORE'),(8,8,'ELECTIVE'),(8,9,'ELECTIVE'),(8,10,'ELECTIVE');

-- 9. CAPITATION & FEE LEDGER
INSERT OR IGNORE INTO capitation_tranches (id, academic_year, term, tranche_label, percentage_split, expected_learners, amount_disbursed, disbursed_date, reference_no, status) VALUES
(1, 2026, 1, 'Term 1 FDSE Capitation (50% Tranche)', 50.0, 8, 88976.0, '2026-01-22', 'MOE-FDSE-2026-T1-40201105', 'RECEIVED');

INSERT OR IGNORE INTO student_fee_ledgers (id, student_id, academic_year, term, votehead_id, billed_amount, capitation_credited, paid_amount, receipt_no, payment_method, payment_date, notes) VALUES
(1, 1, 2026, 1, 7, 18500, 0, 18500, 'RCP-2026-1001', 'MPESA', '2026-01-12', 'Term 1 Boarding Fee (MoE Gazetted Cap)'),
(2, 1, 2026, 1, 1, 2072, 2072, 0, 'CAP-T1-001', 'FDSE_CAPITATION', '2026-01-22', 'Term 1 Tuition Capitation Credit'),
(3, 2, 2026, 1, 7, 18500, 0, 12000, 'RCP-2026-1002', 'BANK', '2026-01-14', 'Partial Term 1 Boarding Payment'),
(4, 3, 2026, 1, 1, 2072, 2072, 0, 'CAP-T1-003', 'FDSE_CAPITATION', '2026-01-22', 'Day scholar zero-tuition FDSE covered'),
(5, 8, 2026, 1, 7, 18500, 0, 18500, 'RCP-2026-1008', 'MPESA', '2026-01-10', 'Grade 12 Boarding Full Settlement');

-- 10. KNEC CBA ASSESSMENTS & 15-15-70 SCORES
INSERT OR IGNORE INTO assessments (id, title, grade, term, academic_year, learning_area_id, assessment_type, weight_percent, max_score, knec_tool_code, created_by_staff_id) VALUES
(1, 'Grade 10 Core Maths SBA Task 1: Real Numbers & Logarithms', 10, 1, 2026, 4, 'SBA_WRITTEN', 15, 100, 'KNEC-G10-MAT-01', 2),
(2, 'Grade 10 Biology SBA Practical: Microscopy & Cell Structure', 10, 1, 2026, 8, 'SBA_PRACTICAL', 15, 100, 'KNEC-G10-BIO-01', 1),
(3, 'Grade 10 Computer Science SBA Project: Algorithm Design', 10, 1, 2026, 12, 'SBA_PROJECT', 15, 100, 'KNEC-G10-CMP-01', 3),
(4, 'Grade 10 History & Citizenship SBA Project', 10, 1, 2026, 24, 'SBA_PROJECT', 15, 100, 'KNEC-G10-HIS-01', 4),
(5, 'Grade 12 Core Maths Grade 10 SBA Carryover', 10, 3, 2024, 4, 'SBA_WRITTEN', 15, 100, 'KNEC-G10-MAT-24', 2),
(6, 'Grade 12 Core Maths Grade 11 SBA Carryover', 11, 3, 2025, 4, 'SBA_PROJECT', 15, 100, 'KNEC-G11-MAT-25', 2),
(7, 'Grade 12 Core Maths National Summative Trial', 12, 1, 2026, 4, 'SUMMATIVE', 70, 100, 'KNEC-G12-MAT-26', 2);

INSERT OR IGNORE INTO assessment_scores (id, assessment_id, student_id, raw_score, percentage, performance_level, achievement_points, teacher_remarks, portfolio_evidence_ref, knec_uploaded) VALUES
(1, 1, 1, 92, 92.0, 'EE1', 8, 'Exceptional analytical mastery of logarithms', 'PORTFOLIO-1-MAT-T1', 1),
(2, 2, 1, 84, 84.0, 'EE2', 7, 'Accurate slide preparation & labelled drawings', 'PORTFOLIO-1-BIO-T1', 1),
(3, 1, 2, 79, 79.0, 'EE2', 7, 'Strong computation speed and accuracy', 'PORTFOLIO-2-MAT-T1', 1),
(4, 3, 2, 88, 88.0, 'EE2', 7, 'Clean Python/pseudocode project artifact', 'PORTFOLIO-2-CMP-T1', 1),
(5, 4, 3, 71, 71.0, 'ME1', 6, 'Well researched civic governance interview', 'PORTFOLIO-3-HIS-T1', 0),
(6, 5, 8, 82, 82.0, 'EE2', 7, 'Grade 10 SBA verified on KNEC CBA portal', 'PORTFOLIO-8-G10-MAT', 1),
(7, 6, 8, 86, 86.0, 'EE2', 7, 'Grade 11 SBA verified on KNEC CBA portal', 'PORTFOLIO-8-G11-MAT', 1),
(8, 7, 8, 91, 91.0, 'EE1', 8, 'Outstanding Grade 12 summative readiness', 'SUMM-8-G12-MAT', 0);

INSERT OR IGNORE INTO csl_logbooks (id, student_id, grade, term, strand, project_title, community_partner, hours_logged, reflection_summary, mentor_name, mentor_signed, status) VALUES
(1, 1, 10, 1, 'ACTION_RESEARCH', 'Clean Water Filtration Awareness for Kangemi Primary', 'Kangemi Community Health Unit', 18.0, 'Tested low-cost biosand filters with Grade 6 pupils and documented turbidity drop.', 'Nurse Beatrice Chege', 1, 'VERIFIED'),
(2, 3, 10, 1, 'CITIZENSHIP', 'Youth Voter & Civic Literacy Drive', 'Westlands Sub-County Youth Desk', 14.5, 'Facilitated peer dialogue on constitutional rights and county budgeting.', 'Chief James Kinyua', 1, 'SUBMITTED'),
(3, 5, 10, 1, 'SOCIAL_ENTREPRENEURSHIP', 'Upcycled Plastics Eco-Art Initiative', 'Nairobi Artisans Cooperative', 20.0, 'Designed decorative wall murals from recycled bottle caps sold at school open day.', 'Mr. Kelvin Wambua', 1, 'EXHIBITED');

-- 11. SUPPLIERS, PROCUREMENT PLAN & PPADA TENDERS (WITH AGPO 30%)
INSERT OR IGNORE INTO procurement_plans (id, financial_year, item_description, votehead_id, procurement_method, estimated_budget, quarter, agpo_reserved, agpo_category, status) VALUES
(1, '2025/2026', 'Grade 10 STEM Lab Reagents & Apparatus', 1, 'RFQ', 420000, 'Q1', 0, 'NONE', 'COMPLETED'),
(2, '2025/2026', 'Dry Foodstuffs & Cereals (Term 1 Boarding)', 7, 'OPEN_TENDER', 950000, 'Q1', 1, 'WOMEN', 'IN_PROGRESS'),
(3, '2025/2026', 'CBC Exercise Books & Stationery Bulk Supply', 1, 'RFQ', 280000, 'Q1', 1, 'YOUTH', 'IN_PROGRESS'),
(4, '2025/2026', 'Classroom Desks & Workshop Benches Repair', 3, 'RFQ', 195000, 'Q2', 1, 'PWD', 'PLANNED');

INSERT OR IGNORE INTO suppliers (id, company_name, kra_pin, tcc_number, tcc_expiry, cr12_reg_no, agpo_category, agpo_cert_no, agpo_expiry, category_supplied, contact_person, phone, email, status) VALUES
(1, 'Savannah Lab & Scientific Ltd', 'P051234901A', 'TCC-2026-88120', '2026-12-15', 'PVT-2019-4410', 'NONE', '', '', 'Laboratory Equipment & Chemicals', 'John Kamau', '+254722890111', 'sales@savannahlab.co.ke', 'ACTIVE'),
(2, 'Mama Amani Fresh & Dry Foods Enterprises', 'A019882311K', 'TCC-2026-44192', '2026-11-30', 'BN-2021-9021', 'WOMEN', 'AGPO-WM-2025-7741', '2027-02-28', 'Catering & Dry Foodstuffs', 'Mercy Wanjala', '+254712339001', 'orders@mamaamani.co.ke', 'ACTIVE'),
(3, 'Vijana Digital & Stationery Hub', 'P052991004Z', 'TCC-2026-31099', '2026-10-20', 'PVT-2022-1198', 'YOUTH', 'AGPO-YT-2025-5520', '2026-12-31', 'Stationery, Textbooks & ICT', 'Kevin Omondi', '+254718442290', 'info@vijanahub.co.ke', 'ACTIVE'),
(4, 'AbleHands Timber & Fabrication Ltd', 'P051774320M', 'TCC-2026-19044', '2026-09-18', 'PVT-2020-3321', 'PWD', 'AGPO-PWD-2025-1102', '2027-01-15', 'School Furniture & Repairs', 'Grace Njeri', '+254733881900', 'grace@ablehands.co.ke', 'ACTIVE');

-- Tender 1: Fully Paid (completed full PPADA pipeline incl. Sec 48 Inspection)
INSERT OR IGNORE INTO tenders (
  id, tender_ref, title, description, plan_id, votehead_id, procurement_method,
  estimated_value, requesting_department, agpo_reserved, status,
  principal_approved_at, evaluation_committee, ppip_published
) VALUES
(1, 'MNSS/TND/2026/001', 'Grade 10 STEM Lab Reagents & Glassware', 'Supply of Grade 10 Chemistry and Biology reagents for SBA practicals',
 1, 1, 'RFQ', 420000, 'STEM Department', 0, 'PAID',
 '2026-01-10 09:30:00', 'Mr. P. Odhiambo (Chair), Mr. D. Kosgei, Mr. B. Mwangi', 0),
(2, 'MNSS/TND/2026/002', 'Term 1 Dry Foodstuffs & Cereals (AGPO Women)', 'Supply of maize, beans, rice and cooking oil for boarding wing',
 2, 7, 'OPEN_TENDER', 950000, 'Boarding & Catering', 1, 'LPO_ISSUED',
 '2026-01-18 11:00:00', 'Ms. F. Ngeno (Chair), CPA S. Kioko, Ms. A. Omar', 1),
(3, 'MNSS/TND/2026/003', 'CBC Exercise Books & Graph Books (AGPO Youth)', 'Supply of 4,500 A4 exercise books and portfolio folders',
 3, 1, 'RFQ', 280000, 'Academics', 1, 'EVALUATION',
 '2026-02-02 14:15:00', 'Mr. P. Odhiambo (Chair), Ms. F. Ngeno', 0),
(4, 'MNSS/TND/2026/004', 'Senior School Workshop Safety Gear', 'Protective goggles, aprons and fire extinguishers for Technical & Engineering track',
 NULL, 3, 'RFQ', 145000, 'Technical & Engineering', 1, 'REQUISITION',
 '', '', 0);

INSERT OR IGNORE INTO tender_bids (id, tender_id, supplier_id, quoted_amount, technical_score, financial_score, total_score, compliant_docs, is_winner, evaluation_notes) VALUES
(1, 1, 1, 398000, 72.0, 20.0, 92.0, 1, 1, 'Lowest evaluated responsive bidder with valid KRA TCC'),
(2, 2, 2, 912000, 74.0, 20.0, 94.0, 1, 1, 'Valid AGPO Women cert verified on Treasury portal'),
(3, 3, 3, 265000, 70.0, 19.0, 89.0, 1, 0, 'Under Evaluation Committee review');

INSERT OR IGNORE INTO purchase_orders (id, lpo_number, order_type, tender_id, supplier_id, total_amount, issued_date, expected_delivery_date, status) VALUES
(1, 'LPO-2026-0001', 'LPO', 1, 1, 398000, '2026-01-16', '2026-01-23', 'PAID'),
(2, 'LPO-2026-0002', 'LPO', 2, 2, 912000, '2026-02-01', '2026-02-10', 'DELIVERED');

INSERT OR IGNORE INTO inspection_certificates (id, cert_number, purchase_order_id, tender_id, inspection_date, committee_chair, committee_members, outcome, quality_remarks) VALUES
(1, 'IAC-2026-0001', 1, 1, '2026-01-22', 'Mr. David Kiprop Kosgei', 'Mr. B. Mwangi, Ms. F. Ngeno', 'ACCEPTED', 'All 42 reagent items verified against LPO specifications and expiry dates.');

INSERT OR IGNORE INTO tender_payments (id, payment_voucher_no, purchase_order_id, inspection_certificate_id, votehead_id, amount_paid, payment_date, payment_method) VALUES
(1, 'PV-2026-0001', 1, 1, 1, 398000, '2026-01-26', 'EFT');

INSERT OR IGNORE INTO asset_disposals (id, asset_tag, item_name, department, condition_grade, disposal_method, reserve_price, realized_amount, disposal_committee_min, status, disposal_date) VALUES
(1, 'AST-2016-088', 'Obsolete 8-4-4 CRT Monitors (14 units)', 'Computer Lab', 'UNSERVICEABLE', 'PUBLIC_AUCTION', 14000, 0, 'BOM-DISP-MIN-04/2026', 'APPROVED', '');

-- 12. MODULAR SYSTEM REGISTRY (CORE + FUTURE EXTENSIONS)
INSERT OR IGNORE INTO system_modules (module_key, title, category, description, enabled, version, config_json, route_path) VALUES
('dashboard',   'Executive Overview',       'CORE', 'MoE, KNEC, TPAD & PPADA AGPO compliance dashboard', 1, '1.0.0', '{}', '/dashboard'),
('students',    'Students & Capitation',    'CORE', 'Grade 10 placement, NEMIS UPI, 7-subject enrollment & MoE voteheads', 1, '1.0.0', '{}', '/students'),
('academics',   'Academics & KNEC CBA',     'CORE', 'KICD pathways, 8-point EE1-BE2 grading, 15-15-70 KCBE & CSL logbooks', 1, '1.0.0', '{}', '/academics'),
('staff',       'Staff, TSC/TPAD & BOM',    'CORE', 'TSC teachers, TPAD appraisals, BOM support staff & leave management', 1, '1.0.0', '{}', '/staff'),
('tenders',     'Tenders & PPADA',          'CORE', 'Procurement plans, RFQ/Open Tenders, AGPO 30%, LPO & Sec. 48 Inspection', 1, '1.0.0', '{}', '/tenders'),
('timetabling', 'Timetabling & Lesson Load','FUTURE_EXTENSION', 'Automated 40-min Senior School slot scheduler respecting 4 lessons/wk CSL & pathway blocks', 0, '0.1.0-stub', '{"slot_minutes":40,"csl_lessons_per_week":4}', '/extensions'),
('inventory',   'Lab, Workshop & Library',  'FUTURE_EXTENSION', 'Stock ledger for STEM reagents, Technical workshop tools & KICD textbooks', 0, '0.1.0-stub', '{}', '/extensions'),
('mpesa_portal','M-Pesa & Guardian Portal', 'FUTURE_EXTENSION', 'Automated Paybill STK reconciliation & parent CBC progress SMS/web portal', 0, '0.1.0-stub', '{}', '/extensions'),
('gov_sync',    'NEMIS / KNEC / PPIP Sync', 'FUTURE_EXTENSION', 'Direct scheduled exports & API bridges to NEMIS, KNEC CBA & tenders.go.ke', 0, '0.1.0-stub', '{}', '/extensions');
