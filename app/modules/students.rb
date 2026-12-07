# frozen_string_literal: true

require 'csv'

module CbcModules
  module Students
    def self.register(registry, db, auth)
      registry.register_module('students', title: 'Students & Capitation', category: 'CORE')

      registry.get '/api/students' do |ctx|
        auth.authenticate!(ctx[:headers])
        q = ctx[:query]
        clauses = ['1=1']
        params = []
        if q['grade'] && !q['grade'].empty?
          clauses << 's.grade = ?'
          params << q['grade'].to_i
        end
        if q['pathway_id'] && !q['pathway_id'].empty?
          clauses << 's.pathway_id = ?'
          params << q['pathway_id'].to_i
        end
        if q['search'] && !q['search'].strip.empty?
          term = "%#{q['search'].strip}%"
          clauses << '(s.full_name LIKE ? OR s.admission_no LIKE ? OR s.knec_assessment_no LIKE ? OR s.nemis_upi LIKE ?)'
          params.concat([term, term, term, term])
        end

        students = db.query(<<~SQL, params)
          SELECT s.*, p.code AS pathway_code, p.name AS pathway_name, t.name AS track_name,
                 (SELECT COUNT(*) FROM student_subjects ss WHERE ss.student_id = s.id) AS subject_count
          FROM students s
          JOIN pathways p ON p.id = s.pathway_id
          JOIN tracks t ON t.id = s.track_id
          WHERE #{clauses.join(' AND ')}
          ORDER BY s.grade ASC, s.id DESC
        SQL
        { students: students }
      end

      registry.get '/api/students/export/nemis' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'DEPUTY_ACADEMICS', 'BURSAR', 'TEACHER')
        rows = db.query(<<~SQL)
          SELECT s.nemis_upi, s.knec_assessment_no, s.admission_no, s.full_name, s.gender, s.dob,
                 s.grade, s.stream, s.boarding_status, p.code AS pathway_code, t.name AS track_name,
                 s.placement_composite, s.capitation_eligible, s.guardian_name, s.guardian_phone
          FROM students s
          JOIN pathways p ON p.id = s.pathway_id
          JOIN tracks t ON t.id = s.track_id
          WHERE s.status = 'ACTIVE'
          ORDER BY s.grade, s.admission_no
        SQL
        csv_body = CSV.generate do |csv|
          csv << %w[NEMIS_UPI KNEC_ASSESSMENT_NO ADMISSION_NO FULL_NAME GENDER DOB GRADE STREAM BOARDING PATHWAY TRACK KJSEA_COMPOSITE CAPITATION_ELIGIBLE GUARDIAN_NAME GUARDIAN_PHONE]
          rows.each do |r|
            csv << [
              r['nemis_upi'], r['knec_assessment_no'], r['admission_no'], r['full_name'], r['gender'], r['dob'],
              r['grade'], r['stream'], r['boarding_status'], r['pathway_code'], r['track_name'],
              r['placement_composite'], r['capitation_eligible'] == 1 ? 'YES' : 'NO', r['guardian_name'], r['guardian_phone']
            ]
          end
        end
        ctx[:raw_response] = {
          status: 200,
          content_type: 'text/csv; charset=utf-8',
          filename: 'nemis_senior_school_learners.csv',
          body: csv_body
        }
      end

      registry.get '/api/students/:id' do |ctx|
        auth.authenticate!(ctx[:headers])
        sid = ctx[:params]['id'].to_i
        student = db.query_one(<<~SQL, [sid])
          SELECT s.*, p.code AS pathway_code, p.name AS pathway_name, t.name AS track_name
          FROM students s
          JOIN pathways p ON p.id = s.pathway_id
          JOIN tracks t ON t.id = s.track_id
          WHERE s.id = ?
        SQL
        raise CbcCore::NotFoundError, 'Student not found' unless student

        subjects = db.query(<<~SQL, [sid])
          SELECT ss.subject_role, la.*
          FROM student_subjects ss
          JOIN learning_areas la ON la.id = ss.learning_area_id
          WHERE ss.student_id = ?
          ORDER BY ss.subject_role ASC, la.id ASC
        SQL

        ledgers = db.query(<<~SQL, [sid])
          SELECT fl.*, v.code AS votehead_code, v.name AS votehead_name
          FROM student_fee_ledgers fl
          JOIN voteheads v ON v.id = fl.votehead_id
          WHERE fl.student_id = ?
          ORDER BY fl.academic_year DESC, fl.term DESC, fl.id DESC
        SQL

        csl = db.query('SELECT * FROM csl_logbooks WHERE student_id = ? ORDER BY id DESC', [sid])

        { student: student, subjects: subjects, fee_ledgers: ledgers, csl_logbooks: csl }
      end

      registry.post '/api/students' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'DEPUTY_ACADEMICS', 'TEACHER')
        b = ctx[:body]
        CbcCore::Helpers.require_fields!(
          b, 'admission_no', 'knec_assessment_no', 'nemis_upi', 'full_name',
          'gender', 'dob', 'grade', 'stream', 'boarding_status', 'pathway_id', 'track_id',
          'guardian_name', 'guardian_phone'
        )

        pathway_id = b['pathway_id'].to_i
        track_id = b['track_id'].to_i
        track = db.query_one('SELECT * FROM tracks WHERE id = ? AND pathway_id = ?', [track_id, pathway_id])
        raise CbcCore::UnprocessableError, 'Selected track does not belong to the chosen Senior School pathway' unless track

        subject_ids = b['learning_area_ids']
        validated_subjects = CbcCore::Helpers.validate_subject_selection!(db, pathway_id, subject_ids)

        kjsea = b['kjsea_score'].to_f
        js_sba = b['js_sba_score'].to_f
        composite = ((kjsea * 0.60) + (js_sba * 0.40)).round(2)

        insert_sql = <<~SQL
          INSERT INTO students (
            admission_no, knec_assessment_no, nemis_upi, full_name, gender, dob, grade, stream, boarding_status,
            pathway_id, track_id, kjsea_score, js_sba_score, placement_composite, kjsea_report_verified,
            guardian_name, guardian_phone, special_needs, capitation_eligible, status, admitted_year
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'ACTIVE', ?)
        SQL
        sid = db.insert(insert_sql, [
          b['admission_no'].strip, b['knec_assessment_no'].strip, b['nemis_upi'].strip, b['full_name'].strip,
          b['gender'], b['dob'], b['grade'].to_i, b['stream'].strip, b['boarding_status'],
          pathway_id, track_id, kjsea, js_sba, composite,
          b.key?('kjsea_report_verified') ? (b['kjsea_report_verified'] ? 1 : 0) : 1,
          b['guardian_name'].strip, b['guardian_phone'].strip, b['special_needs'] || 'None',
          b.key?('capitation_eligible') ? (b['capitation_eligible'] ? 1 : 0) : 1,
          b['admitted_year'] ? b['admitted_year'].to_i : 2026
        ])

        validated_subjects.each do |la|
          role = la['is_compulsory'].to_i == 1 ? 'CORE' : 'ELECTIVE'
          db.execute('INSERT INTO student_subjects (student_id, learning_area_id, subject_role) VALUES (?, ?, ?)', [sid, la['id'], role])
        end

        auth.audit!(user, 'ADMIT_STUDENT', 'students', sid, "Admitted #{b['full_name']} (#{b['admission_no']}) with 7 KICD subjects")
        { student: db.query_one('SELECT * FROM students WHERE id = ?', [sid]), subjects: validated_subjects }
      end

      registry.put '/api/students/:id/subjects' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'DEPUTY_ACADEMICS')
        sid = ctx[:params]['id'].to_i
        student = db.query_one('SELECT * FROM students WHERE id = ?', [sid])
        raise CbcCore::NotFoundError, 'Student not found' unless student

        pathway_id = (ctx[:body]['pathway_id'] || student['pathway_id']).to_i
        track_id = (ctx[:body]['track_id'] || student['track_id']).to_i
        validated = CbcCore::Helpers.validate_subject_selection!(db, pathway_id, ctx[:body]['learning_area_ids'])

        db.execute('UPDATE students SET pathway_id = ?, track_id = ? WHERE id = ?', [pathway_id, track_id, sid])
        db.execute('DELETE FROM student_subjects WHERE student_id = ?', [sid])
        validated.each do |la|
          role = la['is_compulsory'].to_i == 1 ? 'CORE' : 'ELECTIVE'
          db.execute('INSERT INTO student_subjects (student_id, learning_area_id, subject_role) VALUES (?, ?, ?)', [sid, la['id'], role])
        end

        auth.audit!(user, 'UPDATE_SUBJECTS', 'students', sid, 'Updated 7 KICD Senior School learning areas')
        { student_id: sid, subjects: validated }
      end

      registry.get '/api/finance/fees' do |ctx|
        auth.authenticate!(ctx[:headers])
        ledgers = db.query(<<~SQL)
          SELECT fl.*, s.admission_no, s.full_name, s.boarding_status, v.code AS votehead_code, v.name AS votehead_name
          FROM student_fee_ledgers fl
          JOIN students s ON s.id = fl.student_id
          JOIN voteheads v ON v.id = fl.votehead_id
          ORDER BY fl.id DESC
          LIMIT 100
        SQL
        tranches = db.query('SELECT * FROM capitation_tranches ORDER BY academic_year DESC, term DESC')
        voteheads = db.query('SELECT * FROM voteheads ORDER BY id')
        { ledgers: ledgers, capitation_tranches: tranches, voteheads: voteheads }
      end

      registry.post '/api/finance/payments' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'BURSAR')
        b = ctx[:body]
        CbcCore::Helpers.require_fields!(b, 'student_id', 'votehead_id', 'paid_amount', 'receipt_no')

        pay_sql = <<~SQL
          INSERT INTO student_fee_ledgers (
            student_id, academic_year, term, votehead_id, billed_amount, capitation_credited,
            paid_amount, receipt_no, payment_method, payment_date, notes
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        SQL
        id = db.insert(pay_sql, [
          b['student_id'].to_i, b['academic_year'] ? b['academic_year'].to_i : 2026,
          b['term'] ? b['term'].to_i : 1, b['votehead_id'].to_i,
          b['billed_amount'].to_f, b['capitation_credited'].to_f, b['paid_amount'].to_f,
          b['receipt_no'], b['payment_method'] || 'MPESA',
          b['payment_date'] || Time.now.strftime('%Y-%m-%d'), b['notes'].to_s
        ])
        auth.audit!(user, 'RECORD_FEE_PAYMENT', 'student_fee_ledgers', id, "Receipt #{b['receipt_no']} KSh #{b['paid_amount']}")
        { ledger: db.query_one('SELECT * FROM student_fee_ledgers WHERE id = ?', [id]) }
      end

      registry.post '/api/finance/capitation' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'BURSAR')
        b = ctx[:body]
        CbcCore::Helpers.require_fields!(b, 'academic_year', 'term', 'tranche_label', 'percentage_split', 'expected_learners', 'amount_disbursed', 'reference_no')

        cap_sql = <<~SQL
          INSERT INTO capitation_tranches (
            academic_year, term, tranche_label, percentage_split, expected_learners,
            amount_disbursed, disbursed_date, reference_no, status
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        SQL
        id = db.insert(cap_sql, [
          b['academic_year'].to_i, b['term'].to_i, b['tranche_label'], b['percentage_split'].to_f,
          b['expected_learners'].to_i, b['amount_disbursed'].to_f,
          b['disbursed_date'] || Time.now.strftime('%Y-%m-%d'), b['reference_no'], b['status'] || 'RECEIVED'
        ])
        auth.audit!(user, 'RECORD_CAPITATION', 'capitation_tranches', id, "#{b['tranche_label']} KSh #{b['amount_disbursed']}")
        { tranche: db.query_one('SELECT * FROM capitation_tranches WHERE id = ?', [id]) }
      end
    end
  end
end
