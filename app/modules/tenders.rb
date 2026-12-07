# frozen_string_literal: true

require 'csv'

module CbcModules
  module Tenders
    def self.register(registry, db, auth)
      registry.register_module('tenders', title: 'Tenders & PPADA 2015', category: 'CORE')

      registry.get '/api/procurement-plans' do |ctx|
        auth.authenticate!(ctx[:headers])
        plans = db.query(<<~SQL)
          SELECT pp.*, v.code AS votehead_code, v.name AS votehead_name
          FROM procurement_plans pp
          JOIN voteheads v ON v.id = pp.votehead_id
          ORDER BY pp.id DESC
        SQL
        { plans: plans }
      end

      registry.post '/api/procurement-plans' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'PROCUREMENT', 'BURSAR', 'BOM_CHAIR')
        b = ctx[:body]
        CbcCore::Helpers.require_fields!(b, 'financial_year', 'item_description', 'votehead_id', 'procurement_method', 'estimated_budget', 'quarter')

        agpo_cat = b['agpo_category'] || 'NONE'
        sql = <<~SQL
          INSERT INTO procurement_plans (
            financial_year, item_description, votehead_id, procurement_method,
            estimated_budget, quarter, agpo_reserved, agpo_category, status
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'PLANNED')
        SQL
        id = db.insert(sql, [
          b['financial_year'], b['item_description'], b['votehead_id'].to_i, b['procurement_method'],
          b['estimated_budget'].to_f, b['quarter'], agpo_cat != 'NONE' ? 1 : 0, agpo_cat
        ])
        auth.audit!(user, 'CREATE_PROCUREMENT_PLAN', 'procurement_plans', id, b['item_description'])
        { plan: db.query_one('SELECT * FROM procurement_plans WHERE id = ?', [id]) }
      end

      registry.get '/api/suppliers' do |ctx|
        auth.authenticate!(ctx[:headers])
        today = Time.now.strftime('%Y-%m-%d')
        rows = db.query('SELECT * FROM suppliers ORDER BY id DESC').map do |s|
          tcc_valid = s['tcc_expiry'].to_s >= today
          agpo_valid = s['agpo_category'] == 'NONE' || s['agpo_expiry'].to_s >= today
          s.merge('tcc_valid' => tcc_valid, 'agpo_valid' => agpo_valid)
        end
        { suppliers: rows }
      end

      registry.post '/api/suppliers' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'PROCUREMENT')
        b = ctx[:body]
        CbcCore::Helpers.require_fields!(b, 'company_name', 'kra_pin', 'tcc_number', 'tcc_expiry', 'category_supplied', 'contact_person', 'phone')

        agpo_cat = (b['agpo_category'] || 'NONE').upcase
        if agpo_cat != 'NONE' && (b['agpo_cert_no'].to_s.strip.empty? || b['agpo_expiry'].to_s.strip.empty?)
          raise CbcCore::UnprocessableError, 'AGPO-registered suppliers (Youth/Women/PWD) must provide National Treasury AGPO Certificate No. and expiry date'
        end

        sql = <<~SQL
          INSERT INTO suppliers (
            company_name, kra_pin, tcc_number, tcc_expiry, cr12_reg_no, agpo_category, agpo_cert_no,
            agpo_expiry, category_supplied, contact_person, phone, email, status
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'ACTIVE')
        SQL
        id = db.insert(sql, [
          b['company_name'].strip, b['kra_pin'].strip.upcase, b['tcc_number'].strip, b['tcc_expiry'],
          b['cr12_reg_no'].to_s, agpo_cat, b['agpo_cert_no'].to_s, b['agpo_expiry'].to_s,
          b['category_supplied'].strip, b['contact_person'].strip, b['phone'].strip, b['email'].to_s
        ])
        auth.audit!(user, 'REGISTER_SUPPLIER', 'suppliers', id, "#{b['company_name']} (AGPO: #{agpo_cat})")
        { supplier: db.query_one('SELECT * FROM suppliers WHERE id = ?', [id]) }
      end

      registry.get '/api/tenders' do |ctx|
        auth.authenticate!(ctx[:headers])
        tenders = db.query(<<~SQL)
          SELECT t.*, v.code AS votehead_code, v.name AS votehead_name,
                 po.lpo_number, po.order_type, po.total_amount AS lpo_amount,
                 ic.cert_number AS inspection_cert_no, ic.outcome AS inspection_outcome,
                 tp.payment_voucher_no
          FROM tenders t
          JOIN voteheads v ON v.id = t.votehead_id
          LEFT JOIN purchase_orders po ON po.tender_id = t.id
          LEFT JOIN inspection_certificates ic ON ic.tender_id = t.id
          LEFT JOIN tender_payments tp ON tp.purchase_order_id = po.id
          ORDER BY t.id DESC
        SQL
        { tenders: tenders, agpo: Dashboard.compute_agpo_metrics(db) }
      end

      registry.get '/api/tenders/compliance/agpo' do |ctx|
        auth.authenticate!(ctx[:headers])
        Dashboard.compute_agpo_metrics(db)
      end

      registry.get '/api/tenders/export/ppip' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'PROCUREMENT', 'BURSAR', 'BOM_CHAIR')
        rows = db.query(<<~SQL)
          SELECT t.tender_ref, t.title, t.procurement_method, t.estimated_value, t.agpo_reserved, t.status,
                 v.code AS votehead_code, s.company_name AS awarded_supplier, s.agpo_category,
                 po.lpo_number, po.total_amount AS contract_value, po.issued_date
          FROM tenders t
          JOIN voteheads v ON v.id = t.votehead_id
          LEFT JOIN purchase_orders po ON po.tender_id = t.id
          LEFT JOIN suppliers s ON s.id = po.supplier_id
          ORDER BY t.id DESC
        SQL
        csv_body = CSV.generate do |csv|
          csv << %w[TENDER_REF TITLE METHOD VOTEHEAD ESTIMATED_VALUE AGPO_RESERVED STATUS AWARDED_SUPPLIER SUPPLIER_AGPO_CAT LPO_LSO_NO CONTRACT_VALUE ISSUED_DATE]
          rows.each do |r|
            csv << [
              r['tender_ref'], r['title'], r['procurement_method'], r['votehead_code'], r['estimated_value'],
              r['agpo_reserved'] == 1 ? 'YES' : 'NO', r['status'], r['awarded_supplier'], r['agpo_category'],
              r['lpo_number'], r['contract_value'], r['issued_date']
            ]
          end
        end
        ctx[:raw_response] = {
          status: 200,
          content_type: 'text/csv; charset=utf-8',
          filename: 'ppip_school_tender_register.csv',
          body: csv_body
        }
      end

      registry.get '/api/tenders/:id' do |ctx|
        auth.authenticate!(ctx[:headers])
        tid = ctx[:params]['id'].to_i
        tender = db.query_one(<<~SQL, [tid])
          SELECT t.*, v.code AS votehead_code, v.name AS votehead_name
          FROM tenders t
          JOIN voteheads v ON v.id = t.votehead_id
          WHERE t.id = ?
        SQL
        raise CbcCore::NotFoundError, 'Tender not found' unless tender

        bids = db.query(<<~SQL, [tid])
          SELECT tb.*, s.company_name, s.kra_pin, s.agpo_category, s.tcc_expiry
          FROM tender_bids tb
          JOIN suppliers s ON s.id = tb.supplier_id
          WHERE tb.tender_id = ?
          ORDER BY tb.total_score DESC
        SQL
        po = db.query_one(<<~SQL, [tid])
          SELECT po.*, s.company_name, s.agpo_category
          FROM purchase_orders po
          JOIN suppliers s ON s.id = po.supplier_id
          WHERE po.tender_id = ?
        SQL
        inspection = po ? db.query_one('SELECT * FROM inspection_certificates WHERE purchase_order_id = ?', [po['id']]) : nil
        payment = po ? db.query_one('SELECT * FROM tender_payments WHERE purchase_order_id = ?', [po['id']]) : nil

        { tender: tender, bids: bids, purchase_order: po, inspection_certificate: inspection, payment: payment }
      end

      registry.post '/api/tenders' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        b = ctx[:body]
        CbcCore::Helpers.require_fields!(b, 'title', 'description', 'votehead_id', 'procurement_method', 'estimated_value', 'requesting_department')

        est_val = b['estimated_value'].to_f
        raise CbcCore::UnprocessableError, 'Estimated value must be positive' if est_val <= 0

        ref = b['tender_ref'] && !b['tender_ref'].strip.empty? ? b['tender_ref'].strip : "MNSS/TND/#{Time.now.strftime('%Y')}/#{format('%03d', rand(100..999))}-#{Time.now.to_i % 1000}"

        sql = <<~SQL
          INSERT INTO tenders (
            tender_ref, title, description, plan_id, votehead_id, procurement_method,
            estimated_value, requesting_department, requested_by_user_id, agpo_reserved, status, ppip_published
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'REQUISITION', ?)
        SQL
        id = db.insert(sql, [
          ref, b['title'].strip, b['description'].strip,
          b['plan_id'] && !b['plan_id'].to_s.empty? ? b['plan_id'].to_i : nil,
          b['votehead_id'].to_i, b['procurement_method'], est_val,
          b['requesting_department'].strip, user['id'],
          b['agpo_reserved'] ? 1 : 0, b['ppip_published'] ? 1 : 0
        ])
        auth.audit!(user, 'CREATE_REQUISITION', 'tenders', id, "#{ref}: #{b['title']} (KSh #{est_val})")
        { tender: db.query_one('SELECT * FROM tenders WHERE id = ?', [id]) }
      end

      registry.post '/api/tenders/:id/approve' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL')
        tid = ctx[:params]['id'].to_i
        tender = db.query_one('SELECT * FROM tenders WHERE id = ?', [tid])
        raise CbcCore::NotFoundError, 'Tender not found' unless tender
        raise CbcCore::UnprocessableError, 'Only REQUISITION tenders can be approved by the Principal' unless tender['status'] == 'REQUISITION'

        db.execute(
          "UPDATE tenders SET status = 'PRINCIPAL_APPROVED', principal_approved_by = ?, principal_approved_at = datetime('now') WHERE id = ?",
          [user['id'], tid]
        )
        auth.audit!(user, 'PRINCIPAL_APPROVE_TENDER', 'tenders', tid, tender['tender_ref'])
        { tender: db.query_one('SELECT * FROM tenders WHERE id = ?', [tid]) }
      end

      registry.post '/api/tenders/:id/float' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'PROCUREMENT')
        tid = ctx[:params]['id'].to_i
        tender = db.query_one('SELECT * FROM tenders WHERE id = ?', [tid])
        raise CbcCore::NotFoundError, 'Tender not found' unless tender
        raise CbcCore::UnprocessableError, 'Tender must be approved by the Principal (Accounting Officer) before floating' unless tender['status'] == 'PRINCIPAL_APPROVED'

        committee = ctx[:body]['evaluation_committee'].to_s
        ppip = ctx[:body]['ppip_published'] ? 1 : tender['ppip_published']
        db.execute(
          "UPDATE tenders SET status = 'FLOATED', evaluation_committee = ?, ppip_published = ? WHERE id = ?",
          [committee, ppip, tid]
        )
        auth.audit!(user, 'FLOAT_TENDER', 'tenders', tid, tender['tender_ref'])
        { tender: db.query_one('SELECT * FROM tenders WHERE id = ?', [tid]) }
      end

      registry.post '/api/tenders/:id/bids' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'PROCUREMENT')
        tid = ctx[:params]['id'].to_i
        tender = db.query_one('SELECT * FROM tenders WHERE id = ?', [tid])
        raise CbcCore::NotFoundError, 'Tender not found' unless tender
        unless %w[FLOATED EVALUATION PRINCIPAL_APPROVED].include?(tender['status'])
          raise CbcCore::UnprocessableError, "Cannot record bids while tender is in status #{tender['status']}"
        end

        b = ctx[:body]
        CbcCore::Helpers.require_fields!(b, 'supplier_id', 'quoted_amount')
        sid = b['supplier_id'].to_i
        supplier = db.query_one('SELECT * FROM suppliers WHERE id = ?', [sid])
        raise CbcCore::NotFoundError, 'Supplier not found' unless supplier

        if tender['agpo_reserved'].to_i == 1 && supplier['agpo_category'] == 'NONE'
          raise CbcCore::UnprocessableError, 'This tender is AGPO-reserved (Youth/Women/PWD); non-AGPO suppliers cannot bid'
        end

        tech = b['technical_score'].to_f
        fin = b['financial_score'].to_f
        total = (tech + fin).round(2)

        sql = <<~SQL
          INSERT INTO tender_bids (tender_id, supplier_id, quoted_amount, technical_score, financial_score, total_score, compliant_docs, is_winner, evaluation_notes)
          VALUES (?, ?, ?, ?, ?, ?, ?, 0, ?)
          ON CONFLICT(tender_id, supplier_id) DO UPDATE SET
            quoted_amount = excluded.quoted_amount,
            technical_score = excluded.technical_score,
            financial_score = excluded.financial_score,
            total_score = excluded.total_score,
            compliant_docs = excluded.compliant_docs,
            evaluation_notes = excluded.evaluation_notes
        SQL
        db.execute(sql, [
          tid, sid, b['quoted_amount'].to_f, tech, fin, total,
          b.key?('compliant_docs') ? (b['compliant_docs'] ? 1 : 0) : 1,
          b['evaluation_notes'].to_s
        ])
        db.execute("UPDATE tenders SET status = 'EVALUATION' WHERE id = ? AND status = 'FLOATED'", [tid])
        auth.audit!(user, 'RECORD_TENDER_BID', 'tenders', tid, "Supplier #{supplier['company_name']} bid KSh #{b['quoted_amount']}")
        { bids: db.query('SELECT tb.*, s.company_name, s.agpo_category FROM tender_bids tb JOIN suppliers s ON s.id = tb.supplier_id WHERE tb.tender_id = ?', [tid]) }
      end

      registry.post '/api/tenders/:id/evaluate' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'PROCUREMENT', 'DEPUTY_ACADEMICS')
        tid = ctx[:params]['id'].to_i
        tender = db.query_one('SELECT * FROM tenders WHERE id = ?', [tid])
        raise CbcCore::NotFoundError, 'Tender not found' unless tender
        unless %w[FLOATED EVALUATION].include?(tender['status'])
          raise CbcCore::UnprocessableError, "Tender must be in FLOATED or EVALUATION status to award (current: #{tender['status']})"
        end

        b = ctx[:body]
        CbcCore::Helpers.require_fields!(b, 'winning_bid_id')
        bid = db.query_one('SELECT * FROM tender_bids WHERE id = ? AND tender_id = ?', [b['winning_bid_id'].to_i, tid])
        raise CbcCore::NotFoundError, 'Bid not found for this tender' unless bid
        raise CbcCore::UnprocessableError, 'Cannot award a non-compliant bid missing statutory documents' unless bid['compliant_docs'].to_i == 1

        db.execute('UPDATE tender_bids SET is_winner = 0 WHERE tender_id = ?', [tid])
        db.execute('UPDATE tender_bids SET is_winner = 1, evaluation_notes = COALESCE(NULLIF(?, \'\'), evaluation_notes) WHERE id = ?', [b['evaluation_notes'].to_s, bid['id']])
        db.execute(
          "UPDATE tenders SET status = 'AWARDED', evaluation_committee = COALESCE(NULLIF(?, ''), evaluation_committee) WHERE id = ?",
          [b['evaluation_committee'].to_s, tid]
        )
        auth.audit!(user, 'AWARD_TENDER', 'tenders', tid, "Awarded Bid ##{bid['id']} (KSh #{bid['quoted_amount']})")
        { tender: db.query_one('SELECT * FROM tenders WHERE id = ?', [tid]), winning_bid: db.query_one('SELECT * FROM tender_bids WHERE id = ?', [bid['id']]) }
      end

      registry.post '/api/tenders/:id/lpo' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'PROCUREMENT')
        tid = ctx[:params]['id'].to_i
        tender = db.query_one('SELECT * FROM tenders WHERE id = ?', [tid])
        raise CbcCore::NotFoundError, 'Tender not found' unless tender
        raise CbcCore::UnprocessableError, 'Tender must be AWARDED before issuing an LPO/LSO' unless tender['status'] == 'AWARDED'

        winner = db.query_one('SELECT * FROM tender_bids WHERE tender_id = ? AND is_winner = 1', [tid])
        raise CbcCore::UnprocessableError, 'No winning bid recorded for this tender' unless winner

        b = ctx[:body]
        order_type = %w[LPO LSO].include?(b['order_type']) ? b['order_type'] : 'LPO'
        lpo_num = b['lpo_number'] && !b['lpo_number'].strip.empty? ? b['lpo_number'].strip : "#{order_type}-#{Time.now.strftime('%Y')}-#{format('%04d', tid)}-#{rand(10..99)}"

        po_sql = <<~SQL
          INSERT INTO purchase_orders (lpo_number, order_type, tender_id, supplier_id, total_amount, issued_date, expected_delivery_date, issued_by_user_id, status)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'ISSUED')
        SQL
        po_id = db.insert(po_sql, [
          lpo_num, order_type, tid, winner['supplier_id'], winner['quoted_amount'],
          b['issued_date'] || Time.now.strftime('%Y-%m-%d'),
          b['expected_delivery_date'] || (Time.now + (14 * 86_400)).strftime('%Y-%m-%d'),
          user['id']
        ])
        db.execute("UPDATE tenders SET status = 'LPO_ISSUED' WHERE id = ?", [tid])
        auth.audit!(user, 'ISSUE_LPO', 'purchase_orders', po_id, "#{lpo_num} for Tender #{tender['tender_ref']}")
        { purchase_order: db.query_one('SELECT * FROM purchase_orders WHERE id = ?', [po_id]) }
      end

      registry.post '/api/tenders/:id/inspect' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'DEPUTY_ACADEMICS', 'PROCUREMENT', 'TEACHER', 'BOM_CHAIR')
        tid = ctx[:params]['id'].to_i
        po = db.query_one('SELECT * FROM purchase_orders WHERE tender_id = ?', [tid])
        raise CbcCore::NotFoundError, 'Purchase Order (LPO/LSO) not found for this tender' unless po

        b = ctx[:body]
        CbcCore::Helpers.require_fields!(b, 'committee_chair', 'committee_members', 'outcome', 'quality_remarks')
        outcome = b['outcome'].upcase
        raise CbcCore::BadRequestError, 'Outcome must be ACCEPTED, PARTIAL, or REJECTED' unless %w[ACCEPTED PARTIAL REJECTED].include?(outcome)

        cert_num = b['cert_number'] && !b['cert_number'].strip.empty? ? b['cert_number'].strip : "IAC-#{Time.now.strftime('%Y')}-#{format('%04d', po['id'])}-#{rand(10..99)}"
        cert_sql = <<~SQL
          INSERT INTO inspection_certificates (
            cert_number, purchase_order_id, tender_id, inspection_date, committee_chair,
            committee_members, outcome, quality_remarks, signed_by_user_id
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        SQL
        cert_id = db.insert(cert_sql, [
          cert_num, po['id'], tid, b['inspection_date'] || Time.now.strftime('%Y-%m-%d'),
          b['committee_chair'], b['committee_members'], outcome, b['quality_remarks'], user['id']
        ])

        if outcome == 'ACCEPTED'
          db.execute("UPDATE purchase_orders SET status = 'ACCEPTED' WHERE id = ?", [po['id']])
          db.execute("UPDATE tenders SET status = 'INSPECTED' WHERE id = ?", [tid])
        end

        auth.audit!(user, 'SEC48_INSPECTION', 'inspection_certificates', cert_id, "#{cert_num}: #{outcome}")
        { inspection_certificate: db.query_one('SELECT * FROM inspection_certificates WHERE id = ?', [cert_id]) }
      end

      # PPADA Sec. 48 Hard Payment Gate: Payment is BLOCKED without an ACCEPTED Inspection Certificate!
      registry.post '/api/tenders/:id/pay' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'BURSAR')
        tid = ctx[:params]['id'].to_i
        tender = db.query_one('SELECT * FROM tenders WHERE id = ?', [tid])
        raise CbcCore::NotFoundError, 'Tender not found' unless tender

        po = db.query_one('SELECT * FROM purchase_orders WHERE tender_id = ?', [tid])
        raise CbcCore::UnprocessableError, 'Cannot process payment: No LPO/LSO has been issued' unless po

        cert = db.query_one("SELECT * FROM inspection_certificates WHERE purchase_order_id = ? AND outcome = 'ACCEPTED'", [po['id']])
        unless cert
          raise CbcCore::UnprocessableError, 'PPADA Sec. 48 Block: Payment cannot be processed without an ACCEPTED Inspection and Acceptance Committee Certificate'
        end

        b = ctx[:body]
        voucher = b['payment_voucher_no'] && !b['payment_voucher_no'].strip.empty? ? b['payment_voucher_no'].strip : "PV-#{Time.now.strftime('%Y')}-#{format('%04d', po['id'])}-#{rand(10..99)}"
        amount = b['amount_paid'] ? b['amount_paid'].to_f : po['total_amount'].to_f

        pay_sql = <<~SQL
          INSERT INTO tender_payments (
            payment_voucher_no, purchase_order_id, inspection_certificate_id, votehead_id,
            amount_paid, payment_date, payment_method, authorized_by_user_id
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        SQL
        pay_id = db.insert(pay_sql, [
          voucher, po['id'], cert['id'], tender['votehead_id'], amount,
          b['payment_date'] || Time.now.strftime('%Y-%m-%d'), b['payment_method'] || 'EFT', user['id']
        ])

        db.execute("UPDATE purchase_orders SET status = 'PAID' WHERE id = ?", [po['id']])
        db.execute("UPDATE tenders SET status = 'PAID' WHERE id = ?", [tid])
        if tender['plan_id']
          db.execute("UPDATE procurement_plans SET status = 'COMPLETED' WHERE id = ?", [tender['plan_id']])
        end

        auth.audit!(user, 'TENDER_PAYMENT', 'tender_payments', pay_id, "Voucher #{voucher} KSh #{amount} cleared against #{cert['cert_number']}")
        { payment: db.query_one('SELECT * FROM tender_payments WHERE id = ?', [pay_id]) }
      end

      registry.get '/api/disposals' do |ctx|
        auth.authenticate!(ctx[:headers])
        { disposals: db.query('SELECT * FROM asset_disposals ORDER BY id DESC') }
      end

      registry.post '/api/disposals' do |ctx|
        user = auth.authenticate!(ctx[:headers])
        auth.require_role!(user, 'PRINCIPAL', 'PROCUREMENT', 'BURSAR', 'BOM_CHAIR')
        b = ctx[:body]
        CbcCore::Helpers.require_fields!(b, 'asset_tag', 'item_name', 'department', 'condition_grade', 'disposal_method')

        disp_sql = <<~SQL
          INSERT INTO asset_disposals (
            asset_tag, item_name, department, condition_grade, disposal_method,
            reserve_price, realized_amount, disposal_committee_min, status, disposal_date
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        SQL
        id = db.insert(disp_sql, [
          b['asset_tag'], b['item_name'], b['department'], b['condition_grade'], b['disposal_method'],
          b['reserve_price'].to_f, b['realized_amount'].to_f, b['disposal_committee_min'].to_s,
          b['status'] || 'BOARDED', b['disposal_date'].to_s
        ])
        auth.audit!(user, 'CREATE_ASSET_DISPOSAL', 'asset_disposals', id, "#{b['asset_tag']} - #{b['item_name']}")
        { disposal: db.query_one('SELECT * FROM asset_disposals WHERE id = ?', [id]) }
      end
    end
  end
end
