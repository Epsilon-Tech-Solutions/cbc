# frozen_string_literal: true

module CbcModules
  module Staff
    def self.register(registry, db, auth)
      registry.register_module('staff', title: 'Staff, TSC/TPAD & BOM', category: 'CORE')

      registry.get '/api/staff' do |ctx|
        auth.authenticate!(ctx[:headers])
        q = ctx[:query]
        clauses = ['1=1']
        params = []
        if q['employment_type'] && !q['employment_type'].empty?
          clauses << 'st.employment_type = ?'
          params << q['employment_type'].upcase
        end

        rows = db.query(<<~SQL, params)
          SELECT st.*, p.code AS pathway_code, p.name AS pathway_name
          FROM staff st
          LEFT JOIN pathways p ON p.id = st.primary_pathway_id
          WHERE #{clauses.join(' AND ')}
          ORDER BY st.employment_type DESC, st.id ASC
        SQL
        { staff: rows }
      end

      registry.post '/api/staff' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'DEPUTY_ACADEMICS', 'BOM_CHAIR')
        b = ctx[:body]
        CbcCore::Helpers.require_fields!(b, 'staff_code', 'employment_type', 'full_name', 'gender', 'phone', 'role_title', 'department')

        emp_type = b['employment_type'].upcase
        if emp_type == 'TSC' && b['tsc_number'].to_s.strip.empty?
          raise CbcCore::UnprocessableError, 'TSC teachers/administrators require a valid TSC Number'
        end
        if emp_type == 'BOM' && b['contract_ref'].to_s.strip.empty?
          raise CbcCore::UnprocessableError, 'BOM support staff require a Contract Reference'
        end

        sql = <<~SQL
          INSERT INTO staff (
            staff_code, employment_type, tsc_number, contract_ref, full_name, gender, phone, email,
            role_title, department, primary_pathway_id, qualified_subjects, weekly_lesson_load,
            salary_votehead, contract_end_date, status
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'ACTIVE')
        SQL
        id = db.insert(sql, [
          b['staff_code'].strip, emp_type, b['tsc_number'].to_s.strip, b['contract_ref'].to_s.strip,
          b['full_name'].strip, b['gender'], b['phone'].strip, b['email'].to_s.strip,
          b['role_title'].strip, b['department'].strip,
          b['primary_pathway_id'] && !b['primary_pathway_id'].to_s.empty? ? b['primary_pathway_id'].to_i : nil,
          b['qualified_subjects'].to_s, b['weekly_lesson_load'].to_i,
          b['salary_votehead'] || (emp_type == 'TSC' ? 'TSC_EXCHEQUER' : 'SSW'),
          b['contract_end_date'].to_s
        ])
        auth.audit!(user, 'CREATE_STAFF', 'staff', id, "#{emp_type}: #{b['full_name']} (#{b['role_title']})")
        { staff: db.query_one('SELECT * FROM staff WHERE id = ?', [id]) }
      end

      registry.get '/api/tpad' do |ctx|
        auth.authenticate!(ctx[:headers])
        rows = db.query(<<~SQL)
          SELECT tp.*, st.full_name, st.tsc_number, st.role_title, st.department
          FROM tpad_appraisals tp
          JOIN staff st ON st.id = tp.staff_id
          ORDER BY tp.academic_year DESC, tp.term DESC, tp.id DESC
        SQL
        { appraisals: rows }
      end

      registry.post '/api/tpad' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'DEPUTY_ACADEMICS', 'TEACHER')
        b = ctx[:body]
        CbcCore::Helpers.require_fields!(b, 'staff_id', 'academic_year', 'term')

        staff = db.query_one('SELECT * FROM staff WHERE id = ?', [b['staff_id'].to_i])
        raise CbcCore::NotFoundError, 'Staff member not found' unless staff
        raise CbcCore::UnprocessableError, 'TPAD appraisals apply only to TSC teaching/administrative staff' unless staff['employment_type'] == 'TSC'

        sql = <<~SQL
          INSERT INTO tpad_appraisals (
            staff_id, academic_year, term, lesson_observations_count, cpd_hours, targets_met_score,
            appraisal_rating, knec_cba_compliance, status, appraiser_remarks, updated_at
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, datetime('now'))
          ON CONFLICT(staff_id, academic_year, term) DO UPDATE SET
            lesson_observations_count = excluded.lesson_observations_count,
            cpd_hours = excluded.cpd_hours,
            targets_met_score = excluded.targets_met_score,
            appraisal_rating = excluded.appraisal_rating,
            knec_cba_compliance = excluded.knec_cba_compliance,
            status = excluded.status,
            appraiser_remarks = excluded.appraiser_remarks,
            updated_at = datetime('now')
        SQL
        db.execute(sql, [
          b['staff_id'].to_i, b['academic_year'].to_i, b['term'].to_i,
          b['lesson_observations_count'].to_i, b['cpd_hours'].to_f, b['targets_met_score'].to_f,
          b['appraisal_rating'] || 'MEETING_EXPECTATIONS',
          b.key?('knec_cba_compliance') ? (b['knec_cba_compliance'] ? 1 : 0) : 1,
          b['status'] || 'SELF_ASSESSED', b['appraiser_remarks'].to_s
        ])

        row = db.query_one('SELECT * FROM tpad_appraisals WHERE staff_id = ? AND academic_year = ? AND term = ?', [b['staff_id'].to_i, b['academic_year'].to_i, b['term'].to_i])
        auth.audit!(user, 'UPSERT_TPAD', 'tpad_appraisals', row['id'], "#{staff['full_name']} Term #{b['term']} -> #{row['status']}")
        { appraisal: row }
      end

      registry.get '/api/leaves' do |ctx|
        auth.authenticate!(ctx[:headers])
        leaves = db.query(<<~SQL)
          SELECT l.*, st.full_name, st.employment_type, st.role_title
          FROM staff_leaves l
          JOIN staff st ON st.id = l.staff_id
          ORDER BY l.id DESC
        SQL
        { leaves: leaves }
      end

      registry.post '/api/leaves' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        b = ctx[:body]
        CbcCore::Helpers.require_fields!(b, 'staff_id', 'leave_type', 'start_date', 'end_date', 'days_requested', 'reason')

        sql = <<~SQL
          INSERT INTO staff_leaves (staff_id, leave_type, start_date, end_date, days_requested, reason, status)
          VALUES (?, ?, ?, ?, ?, ?, 'PENDING')
        SQL
        id = db.insert(sql, [
          b['staff_id'].to_i, b['leave_type'], b['start_date'], b['end_date'],
          b['days_requested'].to_i, b['reason']
        ])
        auth.audit!(user, 'REQUEST_LEAVE', 'staff_leaves', id, "#{b['leave_type']} (#{b['days_requested']} days)")
        { leave: db.query_one('SELECT * FROM staff_leaves WHERE id = ?', [id]) }
      end

      registry.patch '/api/leaves/:id' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'DEPUTY_ACADEMICS', 'BOM_CHAIR')
        lid = ctx[:params]['id'].to_i
        status = ctx[:body]['status']
        raise CbcCore::BadRequestError, 'Invalid leave status' unless %w[APPROVED REJECTED].include?(status)

        db.execute('UPDATE staff_leaves SET status = ?, approved_by = ? WHERE id = ?', [status, user['full_name'], lid])
        auth.audit!(user, "LEAVE_#{status}", 'staff_leaves', lid, "By #{user['full_name']}")
        { leave: db.query_one('SELECT * FROM staff_leaves WHERE id = ?', [lid]) }
      end
    end
  end
end
