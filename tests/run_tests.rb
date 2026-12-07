# frozen_string_literal: true

require 'minitest/autorun'
require 'json'
require 'tmpdir'
require 'fileutils'
require_relative '../app/server'

class CbcSystemTest < Minitest::Test
  ROOT_DIR = File.expand_path('..', __dir__)

  MockRequest = Struct.new(:request_method, :path, :query_string, :header, :body, keyword_init: true)

  class MockResponse
    attr_accessor :status, :body
    attr_reader :headers

    def initialize
      @status = 200
      @headers = {}
      @body = ''
    end

    def [](k)
      @headers[k.downcase]
    end

    def []=(k, v)
      @headers[k.downcase] = v
    end
  end

  def setup
    @tmpdir = Dir.mktmpdir('cbc_test_')
    @db_path = File.join(@tmpdir, 'test_cbc.sqlite3')
    @app = CbcApplication.new(root_dir: ROOT_DIR, db_path: @db_path)
  end

  def teardown
    FileUtils.rm_rf(@tmpdir)
  end

  def http_request(method, path_with_qs, body: nil, token: nil)
    path, qs = path_with_qs.split('?', 2)
    headers = { 'content-type' => ['application/json'] }
    headers['authorization'] = ["Bearer #{token}"] if token

    req = MockRequest.new(
      request_method: method,
      path: path,
      query_string: qs.to_s,
      header: headers,
      body: body ? JSON.generate(body) : ''
    )
    res = MockResponse.new
    @app.handle_request(req, res)

    parsed = begin
      JSON.parse(res.body)
    rescue StandardError
      res.body
    end
    [res.status.to_i, parsed, res]
  end

  def login(username, password = 'cbc2026!')
    code, body = http_request('POST', '/api/auth/login', body: { username: username, password: password })
    assert_equal 200, code, "Login failed for #{username}: #{body}"
    body['token']
  end

  def test_knec_8_point_scale_and_15_15_70_formula
    assert_equal ['EE1', 8], CbcCore::Helpers.knec_grade_for_percentage(90.0).values_at(:level, :points)
    assert_equal ['EE2', 7], CbcCore::Helpers.knec_grade_for_percentage(75.0).values_at(:level, :points)
    assert_equal ['ME1', 6], CbcCore::Helpers.knec_grade_for_percentage(58.0).values_at(:level, :points)
    assert_equal ['ME2', 5], CbcCore::Helpers.knec_grade_for_percentage(41.0).values_at(:level, :points)
    assert_equal ['AE1', 4], CbcCore::Helpers.knec_grade_for_percentage(31.0).values_at(:level, :points)
    assert_equal ['AE2', 3], CbcCore::Helpers.knec_grade_for_percentage(21.0).values_at(:level, :points)
    assert_equal ['BE1', 2], CbcCore::Helpers.knec_grade_for_percentage(11.0).values_at(:level, :points)
    assert_equal ['BE2', 1], CbcCore::Helpers.knec_grade_for_percentage(0.0).values_at(:level, :points)

    kcbe = CbcCore::Helpers.compute_kcbe_15_15_70(80.0, 80.0, 90.0)
    assert_equal 87.0, kcbe[:final_kcbe_pct]
    assert_equal 'EE2', kcbe[:performance_level]
    assert_equal 7, kcbe[:achievement_points]
  end

  def test_student_placement_and_kicd_7_subject_validation
    deputy_token = login('deputy')

    # 1. Reject fewer than 7 subjects
    code, err = http_request('POST', '/api/students', token: deputy_token, body: {
      admission_no: 'ADM-T-01', knec_assessment_no: 'KNEC-T-01', nemis_upi: 'UPI-T-01',
      full_name: 'Test Learner', gender: 'M', dob: '2010-03-01', grade: 10, stream: '10 North',
      boarding_status: 'BOARDER', pathway_id: 1, track_id: 1, kjsea_score: 80, js_sba_score: 85,
      guardian_name: 'Parent', guardian_phone: '+254700000001',
      learning_area_ids: [1, 2, 4, 6, 8, 9]
    })
    assert_equal 422, code
    assert_match(/7 learning areas/, err['error'])

    # 2. Reject STEM learner enrolled in Essential Maths (id=5) instead of Core Maths (id=4)
    code, err = http_request('POST', '/api/students', token: deputy_token, body: {
      admission_no: 'ADM-T-01', knec_assessment_no: 'KNEC-T-01', nemis_upi: 'UPI-T-01',
      full_name: 'Test Learner', gender: 'M', dob: '2010-03-01', grade: 10, stream: '10 North',
      boarding_status: 'BOARDER', pathway_id: 1, track_id: 1, kjsea_score: 80, js_sba_score: 85,
      guardian_name: 'Parent', guardian_phone: '+254700000001',
      learning_area_ids: [1, 2, 5, 6, 8, 9, 10]
    })
    assert_equal 422, code
    assert_match(/Core Mathematics/, err['error'])

    # 3. Valid STEM Pure Sciences enrollment (ENG=1, KIS=2, MAT_CORE=4, CSL=6 + BIO=8, CHEM=9, PHY=10)
    code, res = http_request('POST', '/api/students', token: deputy_token, body: {
      admission_no: 'ADM-T-02', knec_assessment_no: 'KNEC-T-02', nemis_upi: 'UPI-T-02',
      full_name: 'Kamau Valid Learner', gender: 'M', dob: '2010-03-01', grade: 10, stream: '10 North',
      boarding_status: 'BOARDER', pathway_id: 1, track_id: 1, kjsea_score: 80, js_sba_score: 90,
      guardian_name: 'Parent', guardian_phone: '+254700000002',
      learning_area_ids: [1, 2, 4, 6, 8, 9, 10]
    })
    assert_equal 200, code
    assert_equal 84.0, res['student']['placement_composite']

    # 4. NEMIS CSV Export works
    code, csv_text, raw = http_request('GET', '/api/students/export/nemis', token: deputy_token)
    assert_equal 200, code
    assert_includes raw['content-type'], 'text/csv'
    assert_includes csv_text, 'ADM-T-02'
  end

  def test_assessments_cba_scoring_and_csl
    teacher_token = login('teacher')

    code, created = http_request('POST', '/api/assessments', token: teacher_token, body: {
      title: 'Grade 10 Physics SBA Lab', grade: 10, term: 1, academic_year: 2026,
      learning_area_id: 10, assessment_type: 'SBA_PRACTICAL', max_score: 50
    })
    assert_equal 200, code
    aid = created['assessment']['id']

    # 46/50 = 92% -> EE1 (8 pts)
    code, scored = http_request('POST', "/api/assessments/#{aid}/scores", token: teacher_token, body: {
      student_id: 1, raw_score: 46, teacher_remarks: 'Excellent optics setup', knec_uploaded: true
    })
    assert_equal 200, code
    assert_equal 92.0, scored['score']['percentage']
    assert_equal 'EE1', scored['score']['performance_level']
    assert_equal 8, scored['score']['achievement_points']

    # Check 15-15-70 transcript for seeded Grade 12 student #8
    code, transcript = http_request('GET', '/api/students/8/kcbe-transcript', token: teacher_token)
    assert_equal 200, code
    core_math = transcript['transcript'].find { |t| t['code'] == 'MAT_CORE' }
    assert_equal 'EE2', core_math['kcbe']['performance_level']

    # Create & verify CSL logbook
    code, csl = http_request('POST', '/api/csl-logbooks', token: teacher_token, body: {
      student_id: 2, grade: 10, term: 1, strand: 'LIFE_SKILLS',
      project_title: 'Peer Mentorship Circle', community_partner: 'School Counseling Dept',
      hours_logged: 10, mentor_name: 'Ms. Omar'
    })
    assert_equal 200, code
    code, verified = http_request('PATCH', "/api/csl-logbooks/#{csl['logbook']['id']}", token: teacher_token, body: {
      status: 'VERIFIED', mentor_signed: true
    })
    assert_equal 200, code
    assert_equal 'VERIFIED', verified['logbook']['status']
  end

  def test_staff_tsc_bom_and_tpad_validation
    principal_token = login('principal')

    # Reject TSC without tsc_number
    code, _ = http_request('POST', '/api/staff', token: principal_token, body: {
      staff_code: 'STF-T1', employment_type: 'TSC', full_name: 'Missing TSC',
      gender: 'F', phone: '+254700000100', role_title: 'Teacher', department: 'STEM'
    })
    assert_equal 422, code

    # Reject TPAD for BOM staff (#6)
    code, _ = http_request('POST', '/api/tpad', token: principal_token, body: {
      staff_id: 6, academic_year: 2026, term: 1, targets_met_score: 80
    })
    assert_equal 422, code

    # Valid TPAD update for TSC teacher (#3)
    code, res = http_request('POST', '/api/tpad', token: principal_token, body: {
      staff_id: 3, academic_year: 2026, term: 1, lesson_observations_count: 3,
      cpd_hours: 12, targets_met_score: 89, status: 'SUBMITTED_TSC'
    })
    assert_equal 200, code
    assert_equal 'SUBMITTED_TSC', res['appraisal']['status']
  end

  def test_ppada_tender_workflow_rbac_agpo_and_sec48_payment_gate
    teacher_token = login('teacher')
    principal_token = login('principal')
    proc_token = login('procurement')
    bursar_token = login('bursar')

    # 1. Teacher raises an AGPO-reserved requisition
    code, req_res = http_request('POST', '/api/tenders', token: teacher_token, body: {
      title: 'Grade 10 Carpentry Workshop Timber',
      description: 'Seasoned cypress timber for CBC Technical track',
      votehead_id: 1, procurement_method: 'RFQ', estimated_value: 200_000,
      requesting_department: 'Technical & Engineering', agpo_reserved: true
    })
    assert_equal 200, code
    tid = req_res['tender']['id']

    # 2. Teacher CANNOT approve requisition (Principal only!)
    code, _ = http_request('POST', "/api/tenders/#{tid}/approve", token: teacher_token, body: {})
    assert_equal 403, code

    # 3. Principal approves -> Procurement floats
    code, _ = http_request('POST', "/api/tenders/#{tid}/approve", token: principal_token, body: {})
    assert_equal 200, code
    code, _ = http_request('POST', "/api/tenders/#{tid}/float", token: proc_token, body: {
      evaluation_committee: 'Mr. Odhiambo, Ms. Ngeno'
    })
    assert_equal 200, code

    # 4. Non-AGPO supplier (#1) CANNOT bid on AGPO-reserved tender
    code, err = http_request('POST', "/api/tenders/#{tid}/bids", token: proc_token, body: {
      supplier_id: 1, quoted_amount: 190_000, technical_score: 70, financial_score: 18
    })
    assert_equal 422, code
    assert_match(/AGPO-reserved/, err['error'])

    # 5. AGPO PWD supplier (#4) bids, wins award, and gets LPO
    code, bid_res = http_request('POST', "/api/tenders/#{tid}/bids", token: proc_token, body: {
      supplier_id: 4, quoted_amount: 185_000, technical_score: 74, financial_score: 19
    })
    assert_equal 200, code
    win_bid_id = bid_res['bids'].first['id']

    code, _ = http_request('POST', "/api/tenders/#{tid}/evaluate", token: proc_token, body: { winning_bid_id: win_bid_id })
    assert_equal 200, code
    code, _ = http_request('POST', "/api/tenders/#{tid}/lpo", token: proc_token, body: { order_type: 'LPO' })
    assert_equal 200, code

    # 6. Bursar tries to pay BEFORE Sec. 48 Inspection & Acceptance Certificate -> BLOCKED!
    code, pay_err = http_request('POST', "/api/tenders/#{tid}/pay", token: bursar_token, body: {})
    assert_equal 422, code
    assert_match(/Sec\. 48/, pay_err['error'])

    # 7. Inspection & Acceptance Committee signs ACCEPTED Sec. 48 certificate -> Payment SUCCEEDS!
    code, _ = http_request('POST', "/api/tenders/#{tid}/inspect", token: proc_token, body: {
      committee_chair: 'Mr. David Kosgei',
      committee_members: 'Mr. B. Mwangi, Ms. F. Ngeno',
      outcome: 'ACCEPTED',
      quality_remarks: 'Timber moisture & dimensions verified'
    })
    assert_equal 200, code

    code, pay_ok = http_request('POST', "/api/tenders/#{tid}/pay", token: bursar_token, body: { payment_method: 'EFT' })
    assert_equal 200, code
    assert_equal 185_000.0, pay_ok['payment']['amount_paid']

    # 8. AGPO 30% compliance check & PPIP CSV export
    code, agpo = http_request('GET', '/api/tenders/compliance/agpo', token: proc_token)
    assert_equal 200, code
    assert agpo['compliant'], "Expected AGPO >= 30%, got #{agpo['agpo_percentage']}%"

    code, ppip_csv, _ = http_request('GET', '/api/tenders/export/ppip', token: proc_token)
    assert_equal 200, code
    assert_includes ppip_csv, 'MNSS/TND/'
  end

  def test_extensions_registry_and_school_pathway_toggle
    principal_token = login('principal')

    code, mod = http_request('PATCH', '/api/modules/timetabling', token: principal_token, body: { enabled: true })
    assert_equal 200, code
    assert_equal 1, mod['module']['enabled']

    code, prof = http_request('PATCH', '/api/school-profile', token: principal_token, body: { enabled_pathway_ids: [1, 2] })
    assert_equal 200, code
    assert_equal 'DOUBLE', prof['profile']['pathway_classification']

    # Verify dashboard & static index.html serving
    code, dash = http_request('GET', '/api/dashboard', token: principal_token)
    assert_equal 200, code
    assert_equal 8, dash['students']['total_active']

    code, html, _ = http_request('GET', '/')
    assert_equal 200, code
    assert_includes html, 'Senior School OS'
  end
end
