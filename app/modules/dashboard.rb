# frozen_string_literal: true

module CbcModules
  module Dashboard
    def self.register(registry, db, auth)
      registry.register_module('dashboard', title: 'Executive Overview', category: 'CORE')

      registry.get '/api/dashboard' do |ctx|
        auth.authenticate!(ctx[:headers])
        profile = db.query_one('SELECT * FROM school_profile WHERE id = 1')

        pathway_counts = db.query(<<~SQL)
          SELECT p.code, p.name, COUNT(s.id) AS student_count
          FROM pathways p
          LEFT JOIN students s ON s.pathway_id = p.id AND s.status = 'ACTIVE'
          GROUP BY p.id
          ORDER BY p.id
        SQL

        grade_counts = db.query(<<~SQL)
          SELECT grade, COUNT(*) AS count
          FROM students
          WHERE status = 'ACTIVE'
          GROUP BY grade
          ORDER BY grade
        SQL

        total_students = db.query_one("SELECT COUNT(*) AS c FROM students WHERE status = 'ACTIVE'")['c'].to_i
        tsc_count = db.query_one("SELECT COUNT(*) AS c FROM staff WHERE employment_type = 'TSC' AND status = 'ACTIVE'")['c'].to_i
        bom_count = db.query_one("SELECT COUNT(*) AS c FROM staff WHERE employment_type = 'BOM' AND status = 'ACTIVE'")['c'].to_i

        tpad_stats = db.query_one(<<~SQL, [profile['current_academic_year'], profile['current_term']])
          SELECT
            COUNT(*) AS total,
            SUM(CASE WHEN status IN ('OBSERVED','SUBMITTED_TSC') THEN 1 ELSE 0 END) AS completed
          FROM tpad_appraisals
          WHERE academic_year = ? AND term = ?
        SQL

        capitation_total = db.query_one(
          'SELECT COALESCE(SUM(amount_disbursed), 0) AS total FROM capitation_tranches WHERE academic_year = ?',
          [profile['current_academic_year']]
        )['total'].to_f

        fee_summary = db.query_one(<<~SQL, [profile['current_academic_year']])
          SELECT
            COALESCE(SUM(billed_amount), 0) AS total_billed,
            COALESCE(SUM(capitation_credited), 0) AS total_capitation,
            COALESCE(SUM(paid_amount), 0) AS total_paid
          FROM student_fee_ledgers
          WHERE academic_year = ?
        SQL

        agpo_metrics = compute_agpo_metrics(db)

        tender_counts = db.query(<<~SQL)
          SELECT status, COUNT(*) AS count, COALESCE(SUM(estimated_value), 0) AS value
          FROM tenders
          GROUP BY status
        SQL

        recent_audits = db.query('SELECT * FROM audit_logs ORDER BY id DESC LIMIT 10')

        {
          school_profile: profile,
          students: {
            total_active: total_students,
            by_pathway: pathway_counts,
            by_grade: grade_counts
          },
          staff: {
            tsc_active: tsc_count,
            bom_active: bom_count,
            tpad_total: tpad_stats['total'].to_i,
            tpad_completed: tpad_stats['completed'].to_i
          },
          finance: {
            capitation_received: capitation_total,
            total_billed: fee_summary['total_billed'].to_f,
            total_capitation_credited: fee_summary['total_capitation'].to_f,
            total_parent_paid: fee_summary['total_paid'].to_f
          },
          procurement: {
            agpo: agpo_metrics,
            by_status: tender_counts
          },
          recent_audits: recent_audits
        }
      end
    end

    def self.compute_agpo_metrics(db)
      row = db.query_one(<<~SQL)
        SELECT
          COALESCE(SUM(po.total_amount), 0) AS total_awarded,
          COALESCE(SUM(CASE WHEN s.agpo_category != 'NONE' THEN po.total_amount ELSE 0 END), 0) AS agpo_awarded,
          COALESCE(SUM(CASE WHEN s.agpo_category = 'YOUTH' THEN po.total_amount ELSE 0 END), 0) AS youth_awarded,
          COALESCE(SUM(CASE WHEN s.agpo_category = 'WOMEN' THEN po.total_amount ELSE 0 END), 0) AS women_awarded,
          COALESCE(SUM(CASE WHEN s.agpo_category = 'PWD' THEN po.total_amount ELSE 0 END), 0) AS pwd_awarded
        FROM purchase_orders po
        JOIN suppliers s ON s.id = po.supplier_id
      SQL
      total = row['total_awarded'].to_f
      agpo = row['agpo_awarded'].to_f
      pct = total > 0 ? ((agpo / total) * 100.0).round(2) : 0.0
      {
        total_awarded: total,
        agpo_awarded: agpo,
        agpo_percentage: pct,
        target_percentage: 30.0,
        compliant: total == 0 || pct >= 30.0,
        breakdown: {
          youth: row['youth_awarded'].to_f,
          women: row['women_awarded'].to_f,
          pwd: row['pwd_awarded'].to_f
        }
      }
    end
  end
end
