# frozen_string_literal: true

module CbcModules
  module Assessments
    def self.register(registry, db, auth)
      registry.register_module('assessments', title: 'Assessments & KNEC CBA', category: 'CORE')

      registry.get '/api/assessments' do |ctx|
        auth.authenticate!(ctx[:headers])
        q = ctx[:query]
        clauses = ['1=1']
        params = []
        if q['grade'] && !q['grade'].empty?
          clauses << 'a.grade = ?'
          params << q['grade'].to_i
        end
        if q['learning_area_id'] && !q['learning_area_id'].empty?
          clauses << 'a.learning_area_id = ?'
          params << q['learning_area_id'].to_i
        end

        list = db.query(<<~SQL, params)
          SELECT a.*, la.name AS learning_area_name, la.code AS learning_area_code,
                 (SELECT COUNT(*) FROM assessment_scores sc WHERE sc.assessment_id = a.id) AS scored_count
          FROM assessments a
          JOIN learning_areas la ON la.id = a.learning_area_id
          WHERE #{clauses.join(' AND ')}
          ORDER BY a.academic_year DESC, a.grade ASC, a.id DESC
        SQL
        { assessments: list }
      end

      registry.post '/api/assessments' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'DEPUTY_ACADEMICS', 'TEACHER')
        b = ctx[:body]
        CbcCore::Helpers.require_fields!(b, 'title', 'grade', 'term', 'academic_year', 'learning_area_id', 'assessment_type')

        weight = b['weight_percent'] ? b['weight_percent'].to_f : (b['assessment_type'] == 'SUMMATIVE' ? 70.0 : 15.0)
        max_score = b['max_score'] ? b['max_score'].to_f : 100.0

        sql = <<~SQL
          INSERT INTO assessments (
            title, grade, term, academic_year, learning_area_id, assessment_type,
            weight_percent, max_score, knec_tool_code, created_by_staff_id
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        SQL
        id = db.insert(sql, [
          b['title'].strip, b['grade'].to_i, b['term'].to_i, b['academic_year'].to_i,
          b['learning_area_id'].to_i, b['assessment_type'], weight, max_score,
          b['knec_tool_code'].to_s, user['staff_id']
        ])
        auth.audit!(user, 'CREATE_ASSESSMENT', 'assessments', id, b['title'])
        { assessment: db.query_one('SELECT * FROM assessments WHERE id = ?', [id]) }
      end

      registry.get '/api/assessments/:id/scores' do |ctx|
        auth.authenticate!(ctx[:headers])
        aid = ctx[:params]['id'].to_i
        assessment = db.query_one(<<~SQL, [aid])
          SELECT a.*, la.name AS learning_area_name
          FROM assessments a
          JOIN learning_areas la ON la.id = a.learning_area_id
          WHERE a.id = ?
        SQL
        raise CbcCore::NotFoundError, 'Assessment not found' unless assessment

        scores = db.query(<<~SQL, [aid])
          SELECT sc.*, s.admission_no, s.knec_assessment_no, s.full_name, s.stream
          FROM assessment_scores sc
          JOIN students s ON s.id = sc.student_id
          WHERE sc.assessment_id = ?
          ORDER BY sc.percentage DESC
        SQL
        eligible_students = db.query(<<~SQL, [assessment['grade'], assessment['learning_area_id']])
          SELECT s.id, s.admission_no, s.knec_assessment_no, s.full_name, s.stream
          FROM students s
          JOIN student_subjects ss ON ss.student_id = s.id
          WHERE s.status = 'ACTIVE' AND s.grade = ? AND ss.learning_area_id = ?
          ORDER BY s.full_name
        SQL
        { assessment: assessment, scores: scores, eligible_students: eligible_students }
      end

      registry.post '/api/assessments/:id/scores' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'DEPUTY_ACADEMICS', 'TEACHER')
        aid = ctx[:params]['id'].to_i
        assessment = db.query_one('SELECT * FROM assessments WHERE id = ?', [aid])
        raise CbcCore::NotFoundError, 'Assessment not found' unless assessment

        b = ctx[:body]
        CbcCore::Helpers.require_fields!(b, 'student_id', 'raw_score')
        sid = b['student_id'].to_i
        raw = b['raw_score'].to_f
        max = assessment['max_score'].to_f
        raise CbcCore::UnprocessableError, "Raw score #{raw} cannot be negative or exceed max score #{max}" if raw < 0 || raw > max

        pct = ((raw / max) * 100.0).round(2)
        band = CbcCore::Helpers.knec_grade_for_percentage(pct)

        sql = <<~SQL
          INSERT INTO assessment_scores (
            assessment_id, student_id, raw_score, percentage, performance_level, achievement_points,
            teacher_remarks, portfolio_evidence_ref, knec_uploaded, recorded_by_user_id, recorded_at
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, datetime('now'))
          ON CONFLICT(assessment_id, student_id) DO UPDATE SET
            raw_score = excluded.raw_score,
            percentage = excluded.percentage,
            performance_level = excluded.performance_level,
            achievement_points = excluded.achievement_points,
            teacher_remarks = excluded.teacher_remarks,
            portfolio_evidence_ref = excluded.portfolio_evidence_ref,
            knec_uploaded = excluded.knec_uploaded,
            recorded_by_user_id = excluded.recorded_by_user_id,
            recorded_at = datetime('now')
        SQL
        db.execute(sql, [
          aid, sid, raw, pct, band[:level], band[:points],
          b['teacher_remarks'].to_s, b['portfolio_evidence_ref'].to_s,
          b['knec_uploaded'] ? 1 : 0, user['id']
        ])

        score = db.query_one('SELECT * FROM assessment_scores WHERE assessment_id = ? AND student_id = ?', [aid, sid])
        auth.audit!(user, 'RECORD_CBA_SCORE', 'assessment_scores', score['id'], "Assessment #{aid} Student #{sid}: #{pct}% (#{band[:level]})")
        { score: score, knec_band: band }
      end

      registry.get '/api/students/:id/kcbe-transcript' do |ctx|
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
          SELECT ss.subject_role, la.id AS learning_area_id, la.code, la.name, la.is_technical_vocational
          FROM student_subjects ss
          JOIN learning_areas la ON la.id = ss.learning_area_id
          WHERE ss.student_id = ?
          ORDER BY ss.subject_role ASC, la.id ASC
        SQL

        transcript = subjects.map do |subj|
          rows = db.query(<<~SQL, [sid, subj['learning_area_id']])
            SELECT a.grade, a.assessment_type, AVG(sc.percentage) AS avg_pct
            FROM assessment_scores sc
            JOIN assessments a ON a.id = sc.assessment_id
            WHERE sc.student_id = ? AND a.learning_area_id = ?
            GROUP BY a.grade, a.assessment_type
          SQL
          g10 = rows.select { |r| r['grade'].to_i == 10 && r['assessment_type'] != 'SUMMATIVE' }
          g11 = rows.select { |r| r['grade'].to_i == 11 && r['assessment_type'] != 'SUMMATIVE' }
          g12 = rows.select { |r| r['grade'].to_i == 12 && r['assessment_type'] == 'SUMMATIVE' }

          g10_avg = g10.empty? ? nil : (g10.sum { |r| r['avg_pct'].to_f } / g10.length).round(2)
          g11_avg = g11.empty? ? nil : (g11.sum { |r| r['avg_pct'].to_f } / g11.length).round(2)
          g12_avg = g12.empty? ? nil : (g12.sum { |r| r['avg_pct'].to_f } / g12.length).round(2)

          kcbe = CbcCore::Helpers.compute_kcbe_15_15_70(g10_avg, g11_avg, g12_avg)
          subj.merge('kcbe' => kcbe)
        end

        {
          student: student,
          dual_certification_eligible: subjects.any? { |s| s['is_technical_vocational'].to_i == 1 },
          formula: '15% Grade 10 SBA + 15% Grade 11 SBA + 70% Grade 12 Summative (KNEC 8-Point Scale, no legacy aggregate mean grade)',
          transcript: transcript
        }
      end

      registry.get '/api/csl-logbooks' do |ctx|
        auth.authenticate!(ctx[:headers])
        logs = db.query(<<~SQL)
          SELECT c.*, s.admission_no, s.full_name, s.grade
          FROM csl_logbooks c
          JOIN students s ON s.id = c.student_id
          ORDER BY c.id DESC
        SQL
        { logbooks: logs }
      end

      registry.post '/api/csl-logbooks' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'DEPUTY_ACADEMICS', 'TEACHER')
        b = ctx[:body]
        CbcCore::Helpers.require_fields!(b, 'student_id', 'grade', 'term', 'strand', 'project_title', 'community_partner', 'hours_logged')

        sql = <<~SQL
          INSERT INTO csl_logbooks (
            student_id, grade, term, strand, project_title, community_partner,
            hours_logged, reflection_summary, mentor_name, mentor_signed, status
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        SQL
        id = db.insert(sql, [
          b['student_id'].to_i, b['grade'].to_i, b['term'].to_i, b['strand'],
          b['project_title'], b['community_partner'], b['hours_logged'].to_f,
          b['reflection_summary'].to_s, b['mentor_name'].to_s,
          b['mentor_signed'] ? 1 : 0, b['status'] || 'SUBMITTED'
        ])
        auth.audit!(user, 'CREATE_CSL_LOGBOOK', 'csl_logbooks', id, b['project_title'])
        { logbook: db.query_one('SELECT * FROM csl_logbooks WHERE id = ?', [id]) }
      end

      registry.patch '/api/csl-logbooks/:id' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'DEPUTY_ACADEMICS', 'TEACHER')
        lid = ctx[:params]['id'].to_i
        b = ctx[:body]
        db.execute(
          'UPDATE csl_logbooks SET status = COALESCE(?, status), mentor_signed = COALESCE(?, mentor_signed) WHERE id = ?',
          [b['status'], b.key?('mentor_signed') ? (b['mentor_signed'] ? 1 : 0) : nil, lid]
        )
        auth.audit!(user, 'UPDATE_CSL_LOGBOOK', 'csl_logbooks', lid, "Status -> #{b['status']}")
        { logbook: db.query_one('SELECT * FROM csl_logbooks WHERE id = ?', [lid]) }
      end
    end
  end
end
