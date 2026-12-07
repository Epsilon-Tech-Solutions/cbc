import { api, ksh, esc, openModal, toast } from '../api.js';

const PIPELINE_STEPS = [
  'REQUISITION', 'PRINCIPAL_APPROVED', 'FLOATED', 'EVALUATION', 'AWARDED', 'LPO_ISSUED', 'INSPECTED', 'PAID'
];

export async function renderTenders(container) {
  let activeTab = 'pipeline';
  const curriculum = await api('/api/curriculum');

  async function draw() {
    if (activeTab === 'pipeline') await drawPipeline();
    else if (activeTab === 'suppliers') await drawSuppliers();
    else if (activeTab === 'plans') await drawPlans();
    else await drawDisposals();
  }

  function tabsHtml() {
    return `
      <div class="tabs">
        <button class="tab-btn ${activeTab === 'pipeline' ? 'active' : ''}" data-tab="pipeline">Tenders & PPADA Lifecycle</button>
        <button class="tab-btn ${activeTab === 'suppliers' ? 'active' : ''}" data-tab="suppliers">Suppliers & AGPO Registry</button>
        <button class="tab-btn ${activeTab === 'plans' ? 'active' : ''}" data-tab="plans">Annual Procurement Plan</button>
        <button class="tab-btn ${activeTab === 'disposals' ? 'active' : ''}" data-tab="disposals">Asset Disposal Register</button>
      </div>
    `;
  }

  function bindTabs() {
    container.querySelectorAll('.tab-btn').forEach((b) => {
      b.addEventListener('click', () => { activeTab = b.dataset.tab; draw(); });
    });
  }

  async function drawPipeline() {
    const [{ tenders, agpo }, { plans }, { suppliers }] = await Promise.all([
      api('/api/tenders'),
      api('/api/procurement-plans'),
      api('/api/suppliers')
    ]);

    container.innerHTML = `
      ${tabsHtml()}
      <div class="alert ${agpo.compliant ? 'alert-emerald' : 'alert-danger'}" style="margin-bottom:16px;display:flex;justify-content:space-between;align-items:center;flex-wrap:wrap;gap:10px">
        <div>
          <strong>PPADA AGPO 30% Compliance:</strong> ${agpo.agpo_percentage}% awarded to Youth, Women & PWDs (${ksh(agpo.agpo_awarded)} of ${ksh(agpo.total_awarded)})
          — Youth: ${ksh(agpo.breakdown.youth)} · Women: ${ksh(agpo.breakdown.women)} · PWDs: ${ksh(agpo.breakdown.pwd)}
        </div>
        <span class="badge ${agpo.compliant ? 'badge-emerald' : 'badge-danger'}">${agpo.compliant ? 'STATUTORY COMPLIANT (≥30%)' : 'BELOW 30% TARGET'}</span>
      </div>

      <div class="card">
        <div class="card-header">
          <div>
            <h3 class="card-title">School Procurement Pipeline (PPADA 2015 / Regs 2020)</h3>
            <p class="muted">Enforces Accounting Officer approval, Evaluation Committee scoring, LPO/LSO, and mandatory Sec. 48 Inspection Certificate before payment.</p>
          </div>
          <div class="toolbar">
            <button id="ppip-export-btn" class="btn btn-secondary">Export PPIP CSV</button>
            <button id="new-tender-btn" class="btn btn-primary">+ Raise Requisition</button>
          </div>
        </div>
        <div class="table-wrap">
          <table>
            <thead><tr><th>Ref</th><th>Title & Dept</th><th>Method & Votehead</th><th>Est. Value</th><th>AGPO</th><th>Status</th><th>LPO / Sec. 48 / Voucher</th><th>Manage</th></tr></thead>
            <tbody>
              ${tenders.map((t) => `
                <tr>
                  <td><strong>${esc(t.tender_ref)}</strong></td>
                  <td><strong>${esc(t.title)}</strong><div class="muted">${esc(t.requesting_department)}</div></td>
                  <td><span class="badge badge-neutral">${esc(t.procurement_method)}</span><div class="muted">${esc(t.votehead_code)}</div></td>
                  <td>${ksh(t.estimated_value)}</td>
                  <td>${t.agpo_reserved ? '<span class="badge badge-emerald">AGPO</span>' : '<span class="badge badge-neutral">Open</span>'}</td>
                  <td><span class="badge ${t.status === 'PAID' || t.status === 'INSPECTED' ? 'badge-emerald' : 'badge-blue'}">${esc(t.status)}</span></td>
                  <td class="muted">
                    ${t.lpo_number ? `<div>${esc(t.lpo_number)} (${ksh(t.lpo_amount)})</div>` : ''}
                    ${t.inspection_cert_no ? `<div>Sec.48: ${esc(t.inspection_cert_no)}</div>` : ''}
                    ${t.payment_voucher_no ? `<div>PV: ${esc(t.payment_voucher_no)}</div>` : ''}
                  </td>
                  <td><button class="btn btn-sm btn-primary manage-tnd-btn" data-id="${t.id}">Workflow</button></td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </div>
      </div>
    `;
    bindTabs();

    container.querySelector('#ppip-export-btn').addEventListener('click', async () => {
      try {
        const csv = await api('/api/tenders/export/ppip', { rawText: true });
        const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
        const url = URL.createObjectURL(blob);
        const a = document.createElement('a');
        a.href = url;
        a.download = 'ppip_school_tender_register.csv';
        a.click();
        URL.revokeObjectURL(url);
        toast('PPIP tender register exported');
      } catch (err) {
        toast(err.message, 'error');
      }
    });

    container.querySelector('#new-tender-btn').addEventListener('click', () => {
      openModal('Raise Department Procurement Requisition', `
        <form id="req-form" class="form-stack">
          <label><span>Title</span><input name="title" required placeholder="e.g. Grade 10 Aviation Workshop Tools" /></label>
          <label><span>Technical Specifications / Description</span><textarea name="description" rows="2" required></textarea></label>
          <div class="grid-3">
            <label><span>Votehead</span><select name="votehead_id">${curriculum.voteheads.map((v) => `<option value="${v.id}">${esc(v.code)} — ${esc(v.name)}</option>`).join('')}</select></label>
            <label><span>Method (PPADA)</span><select name="procurement_method"><option value="RFQ">Request for Quotations (RFQ)</option><option value="OPEN_TENDER">Open Tender</option><option value="RESTRICTED">Restricted Tender</option><option value="LOW_VALUE">Low Value Procurement</option><option value="DIRECT">Direct (Sec. 103)</option></select></label>
            <label><span>Est. Value (KSh)</span><input type="number" name="estimated_value" required value="150000" /></label>
          </div>
          <div class="grid-2">
            <label><span>Requesting Department</span><input name="requesting_department" required value="STEM Department" /></label>
            <label><span>Annual Plan Link (Optional)</span><select name="plan_id"><option value="">-- Unlinked / Emergency --</option>${plans.map((p) => `<option value="${p.id}">${esc(p.item_description)}</option>`).join('')}</select></label>
          </div>
          <label class="check-chip"><input type="checkbox" name="agpo_reserved" value="1" checked /> Reserve exclusively for AGPO (Youth / Women / PWDs)</label>
          <div class="modal-actions"><button type="submit" class="btn btn-primary">Submit Requisition</button></div>
        </form>
      `, (body, close) => {
        body.querySelector('#req-form').addEventListener('submit', async (e) => {
          e.preventDefault();
          const payload = Object.fromEntries(new FormData(e.target).entries());
          payload.agpo_reserved = !!body.querySelector('input[name="agpo_reserved"]').checked;
          try {
            await api('/api/tenders', { method: 'POST', body: payload });
            toast('Procurement requisition submitted for Principal approval');
            close();
            await drawPipeline();
          } catch (err) {
            toast(err.message, 'error');
          }
        });
      });
    });

    container.querySelectorAll('.manage-tnd-btn').forEach((btn) => {
      btn.addEventListener('click', () => openTenderLifecycle(btn.dataset.id, suppliers));
    });
  }

  async function openTenderLifecycle(tenderId, suppliers) {
    const data = await api(`/api/tenders/${tenderId}`);
    const t = data.tender;
    const stepIdx = PIPELINE_STEPS.indexOf(t.status);

    openModal(`PPADA Workflow — ${t.tender_ref}`, `
      <div style="margin-bottom:10px">
        <strong>${esc(t.title)}</strong>
        <p class="muted">${esc(t.description)} · Votehead: ${esc(t.votehead_name)} · Method: ${esc(t.procurement_method)} · Est: ${ksh(t.estimated_value)}</p>
      </div>
      <div class="step-chain">
        ${PIPELINE_STEPS.map((st, i) => `
          <span class="step-node ${i < stepIdx ? 'done' : (i === stepIdx ? 'current' : '')}">${esc(st)}</span>
        `).join('')}
      </div>

      <div id="stage-actions" class="card" style="background:var(--surface-alt)"></div>

      <div class="card">
        <h4 style="margin:0 0 8px">Supplier Bids & Evaluation Committee Scores (${data.bids.length})</h4>
        <div class="table-wrap">
          <table>
            <thead><tr><th>Supplier</th><th>AGPO</th><th>Quoted</th><th>Tech</th><th>Fin</th><th>Total</th><th>Winner</th></tr></thead>
            <tbody>
              ${data.bids.length ? data.bids.map((b) => `
                <tr>
                  <td><strong>${esc(b.company_name)}</strong><div class="muted">PIN: ${esc(b.kra_pin)}</div></td>
                  <td><span class="badge ${b.agpo_category !== 'NONE' ? 'badge-emerald' : 'badge-neutral'}">${esc(b.agpo_category)}</span></td>
                  <td>${ksh(b.quoted_amount)}</td>
                  <td>${b.technical_score}</td>
                  <td>${b.financial_score}</td>
                  <td><strong>${b.total_score}</strong></td>
                  <td>${b.is_winner ? '<span class="badge badge-emerald">AWARDED</span>' : '—'}</td>
                </tr>
              `).join('') : '<tr><td colspan="7" class="muted">No bids recorded yet</td></tr>'}
            </tbody>
          </table>
        </div>
      </div>

      ${data.purchase_order ? `
        <div class="alert alert-emerald" style="margin-bottom:10px">
          <strong>${esc(data.purchase_order.order_type)} Issued:</strong> ${esc(data.purchase_order.lpo_number)} to ${esc(data.purchase_order.company_name)} for ${ksh(data.purchase_order.total_amount)} (Expected: ${esc(data.purchase_order.expected_delivery_date)})
        </div>
      ` : ''}
      ${data.inspection_certificate ? `
        <div class="alert alert-emerald" style="margin-bottom:10px">
          <strong>Sec. 48 Inspection & Acceptance Certificate (${esc(data.inspection_certificate.cert_number)}):</strong> ${esc(data.inspection_certificate.outcome)} — Chair: ${esc(data.inspection_certificate.committee_chair)} (${esc(data.inspection_certificate.quality_remarks)})
        </div>
      ` : ''}
      ${data.payment ? `
        <div class="alert alert-emerald">
          <strong>Payment Cleared:</strong> Voucher ${esc(data.payment.payment_voucher_no)} · ${ksh(data.payment.amount_paid)} via ${esc(data.payment.payment_method)} on ${esc(data.payment.payment_date)}
        </div>
      ` : ''}
    `, (body) => {
      const box = body.querySelector('#stage-actions');
      const eligibleSuppliers = t.agpo_reserved ? suppliers.filter((s) => s.agpo_category !== 'NONE') : suppliers;

      if (t.status === 'REQUISITION') {
        box.innerHTML = `
          <h4 style="margin:0 0 8px">Gate 1: Accounting Officer (Principal) Approval</h4>
          <button id="act-approve" class="btn btn-primary">Approve Requisition (Principal Only)</button>
        `;
        box.querySelector('#act-approve').addEventListener('click', () => runAction(`/api/tenders/${t.id}/approve`, {}, 'Requisition approved'));
      } else if (t.status === 'PRINCIPAL_APPROVED') {
        box.innerHTML = `
          <h4 style="margin:0 0 8px">Gate 2: Float Tender / RFQ & Appoint Evaluation Committee</h4>
          <form id="float-form" class="form-stack">
            <label><span>Ad-Hoc Evaluation Committee Members</span><input name="evaluation_committee" required value="Mr. P. Odhiambo (Chair), Ms. F. Ngeno, CPA S. Kioko" /></label>
            <label class="check-chip"><input type="checkbox" name="ppip_published" value="1" /> Publish notice on PPIP (tenders.go.ke)</label>
            <div><button type="submit" class="btn btn-primary">Float Tender / RFQ</button></div>
          </form>
        `;
        box.querySelector('#float-form').addEventListener('submit', (e) => {
          e.preventDefault();
          const payload = Object.fromEntries(new FormData(e.target).entries());
          payload.ppip_published = !!box.querySelector('input[name="ppip_published"]').checked;
          runAction(`/api/tenders/${t.id}/float`, payload, 'Tender floated to suppliers');
        });
      } else if (t.status === 'FLOATED' || t.status === 'EVALUATION') {
        box.innerHTML = `
          <h4 style="margin:0 0 8px">Gate 3: Record Supplier Bid & Award Evaluation</h4>
          <form id="bid-form" class="form-stack" style="margin-bottom:12px">
            <div class="grid-4" style="display:grid;grid-template-columns:2fr 1fr 1fr 1fr;gap:8px">
              <label><span>Supplier ${t.agpo_reserved ? '(AGPO Only)' : ''}</span><select name="supplier_id">${eligibleSuppliers.map((s) => `<option value="${s.id}">${esc(s.company_name)} (${esc(s.agpo_category)})</option>`).join('')}</select></label>
              <label><span>Quoted (KSh)</span><input type="number" name="quoted_amount" value="${t.estimated_value}" required /></label>
              <label><span>Tech (/80)</span><input type="number" name="technical_score" value="72" /></label>
              <label><span>Fin (/20)</span><input type="number" name="financial_score" value="19" /></label>
            </div>
            <div><button type="submit" class="btn btn-secondary">Record Evaluated Bid</button></div>
          </form>
          ${data.bids.length ? `
            <div style="display:flex;gap:8px;align-items:center;flex-wrap:wrap;border-top:1px solid var(--border);padding-top:10px">
              <select id="win-bid-sel">${data.bids.map((b) => `<option value="${b.id}">${esc(b.company_name)} — ${ksh(b.quoted_amount)} (Score ${b.total_score})</option>`).join('')}</select>
              <button id="act-award" class="btn btn-primary">Award Winning Bid</button>
            </div>
          ` : ''}
        `;
        box.querySelector('#bid-form').addEventListener('submit', (e) => {
          e.preventDefault();
          runAction(`/api/tenders/${t.id}/bids`, Object.fromEntries(new FormData(e.target).entries()), 'Supplier bid recorded');
        });
        const awardBtn = box.querySelector('#act-award');
        if (awardBtn) {
          awardBtn.addEventListener('click', () => {
            const winning_bid_id = box.querySelector('#win-bid-sel').value;
            runAction(`/api/tenders/${t.id}/evaluate`, { winning_bid_id }, 'Tender awarded');
          });
        }
      } else if (t.status === 'AWARDED') {
        box.innerHTML = `
          <h4 style="margin:0 0 8px">Gate 4: Issue Local Purchase / Service Order (LPO/LSO)</h4>
          <form id="lpo-form" class="form-stack">
            <div class="grid-2">
              <label><span>Order Type</span><select name="order_type"><option value="LPO">LPO (Goods)</option><option value="LSO">LSO (Services)</option></select></label>
              <label><span>Expected Delivery Date</span><input type="date" name="expected_delivery_date" value="2026-03-20" /></label>
            </div>
            <div><button type="submit" class="btn btn-primary">Issue Official LPO / LSO</button></div>
          </form>
        `;
        box.querySelector('#lpo-form').addEventListener('submit', (e) => {
          e.preventDefault();
          runAction(`/api/tenders/${t.id}/lpo`, Object.fromEntries(new FormData(e.target).entries()), 'LPO/LSO issued');
        });
      } else if (t.status === 'LPO_ISSUED') {
        box.innerHTML = `
          <h4 style="margin:0 0 8px">Gate 5: PPADA Sec. 48 Inspection & Acceptance Committee (Required Before Payment)</h4>
          <div class="alert alert-gold" style="margin-bottom:10px">Payment is blocked until the Inspection & Acceptance Committee certifies delivery quality and quantities.</div>
          <form id="inspect-form" class="form-stack">
            <div class="grid-3">
              <label><span>Committee Chair</span><input name="committee_chair" required value="Mr. David Kiprop Kosgei" /></label>
              <label><span>Members</span><input name="committee_members" required value="Mr. B. Mwangi, Ms. F. Ngeno" /></label>
              <label><span>Outcome</span><select name="outcome"><option value="ACCEPTED">ACCEPTED</option><option value="PARTIAL">PARTIAL</option><option value="REJECTED">REJECTED</option></select></label>
            </div>
            <label><span>Quality & Quantity Verification Remarks</span><input name="quality_remarks" required value="Delivered goods match LPO specifications and standards" /></label>
            <div style="display:flex;gap:10px">
              <button type="submit" class="btn btn-primary">Sign Sec. 48 Certificate</button>
              <button type="button" id="test-pay-block" class="btn btn-danger">Test Payment Before Sec. 48</button>
            </div>
          </form>
        `;
        box.querySelector('#inspect-form').addEventListener('submit', (e) => {
          e.preventDefault();
          runAction(`/api/tenders/${t.id}/inspect`, Object.fromEntries(new FormData(e.target).entries()), 'Sec. 48 Certificate signed');
        });
        box.querySelector('#test-pay-block').addEventListener('click', () => {
          runAction(`/api/tenders/${t.id}/pay`, {}, 'Payment cleared');
        });
      } else if (t.status === 'INSPECTED') {
        box.innerHTML = `
          <h4 style="margin:0 0 8px">Gate 6: Bursar / Principal Payment Clearance</h4>
          <form id="pay-form" class="form-stack">
            <div class="grid-2">
              <label><span>Payment Method</span><select name="payment_method"><option value="EFT">Bank EFT</option><option value="RTGS">RTGS</option><option value="CHEQUE">Cheque</option></select></label>
              <label><span>Amount (KSh)</span><input type="number" name="amount_paid" value="${data.purchase_order.total_amount}" /></label>
            </div>
            <div><button type="submit" class="btn btn-primary">Authorize Payment Voucher</button></div>
          </form>
        `;
        box.querySelector('#pay-form').addEventListener('submit', (e) => {
          e.preventDefault();
          runAction(`/api/tenders/${t.id}/pay`, Object.fromEntries(new FormData(e.target).entries()), 'Payment voucher processed');
        });
      } else {
        box.innerHTML = '<div class="alert alert-emerald">Full PPADA procurement lifecycle completed and audited.</div>';
      }
    });

    async function runAction(url, body, okMsg) {
      try {
        await api(url, { method: 'POST', body });
        toast(okMsg);
        await openTenderLifecycle(tenderId, suppliers);
        await drawPipeline();
      } catch (err) {
        toast(err.message, 'error');
      }
    }
  }

  async function drawSuppliers() {
    const { suppliers } = await api('/api/suppliers');
    container.innerHTML = `
      ${tabsHtml()}
      <div class="card">
        <div class="card-header">
          <h3 class="card-title">Registered Suppliers & Statutory Compliance (KRA PIN, TCC & AGPO)</h3>
          <button id="add-sup-btn" class="btn btn-primary">+ Register Supplier</button>
        </div>
        <div class="table-wrap">
          <table>
            <thead><tr><th>Company Name</th><th>KRA PIN</th><th>TCC Expiry</th><th>AGPO Category & Cert</th><th>Category Supplied</th><th>Contact</th></tr></thead>
            <tbody>
              ${suppliers.map((s) => `
                <tr>
                  <td><strong>${esc(s.company_name)}</strong><div class="muted">${esc(s.cr12_reg_no)}</div></td>
                  <td>${esc(s.kra_pin)}</td>
                  <td><span class="badge ${s.tcc_valid ? 'badge-emerald' : 'badge-danger'}">${esc(s.tcc_expiry)}</span></td>
                  <td>
                    <span class="badge ${s.agpo_category !== 'NONE' ? 'badge-emerald' : 'badge-neutral'}">${esc(s.agpo_category)}</span>
                    ${s.agpo_cert_no ? `<div class="muted">${esc(s.agpo_cert_no)} (exp ${esc(s.agpo_expiry)})</div>` : ''}
                  </td>
                  <td>${esc(s.category_supplied)}</td>
                  <td>${esc(s.contact_person)}<div class="muted">${esc(s.phone)}</div></td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </div>
      </div>
    `;
    bindTabs();

    container.querySelector('#add-sup-btn').addEventListener('click', () => {
      openModal('Register Supplier', `
        <form id="sup-form" class="form-stack">
          <div class="grid-2">
            <label><span>Company Name</span><input name="company_name" required /></label>
            <label><span>Category Supplied</span><input name="category_supplied" required placeholder="e.g. Lab Equipment / Foodstuffs" /></label>
          </div>
          <div class="grid-3">
            <label><span>KRA PIN</span><input name="kra_pin" required placeholder="P05..." /></label>
            <label><span>TCC Number</span><input name="tcc_number" required placeholder="TCC-2026-..." /></label>
            <label><span>TCC Expiry</span><input type="date" name="tcc_expiry" required value="2027-06-30" /></label>
          </div>
          <div class="grid-3">
            <label><span>AGPO Category</span><select name="agpo_category"><option value="NONE">NONE (General)</option><option value="YOUTH">YOUTH (AGPO)</option><option value="WOMEN">WOMEN (AGPO)</option><option value="PWD">PWD (AGPO)</option></select></label>
            <label><span>AGPO Cert No.</span><input name="agpo_cert_no" placeholder="Required if AGPO" /></label>
            <label><span>AGPO Expiry</span><input type="date" name="agpo_expiry" /></label>
          </div>
          <div class="grid-2">
            <label><span>Contact Person</span><input name="contact_person" required /></label>
            <label><span>Phone</span><input name="phone" required placeholder="+2547..." /></label>
          </div>
          <div class="modal-actions"><button type="submit" class="btn btn-primary">Save Supplier</button></div>
        </form>
      `, (body, close) => {
        body.querySelector('#sup-form').addEventListener('submit', async (e) => {
          e.preventDefault();
          try {
            await api('/api/suppliers', { method: 'POST', body: Object.fromEntries(new FormData(e.target).entries()) });
            toast('Supplier registered');
            close();
            await drawSuppliers();
          } catch (err) {
            toast(err.message, 'error');
          }
        });
      });
    });
  }

  async function drawPlans() {
    const { plans } = await api('/api/procurement-plans');
    container.innerHTML = `
      ${tabsHtml()}
      <div class="card">
        <div class="card-header">
          <h3 class="card-title">Annual School Procurement Plan</h3>
          <button id="add-plan-btn" class="btn btn-primary">+ Add Plan Item</button>
        </div>
        <div class="table-wrap">
          <table>
            <thead><tr><th>FY</th><th>Item Description</th><th>Votehead</th><th>Method</th><th>Budget</th><th>Quarter</th><th>AGPO</th><th>Status</th></tr></thead>
            <tbody>
              ${plans.map((p) => `
                <tr>
                  <td>${esc(p.financial_year)}</td>
                  <td><strong>${esc(p.item_description)}</strong></td>
                  <td>${esc(p.votehead_code)}</td>
                  <td>${esc(p.procurement_method)}</td>
                  <td><strong>${ksh(p.estimated_budget)}</strong></td>
                  <td>${esc(p.quarter)}</td>
                  <td><span class="badge ${p.agpo_category !== 'NONE' ? 'badge-emerald' : 'badge-neutral'}">${esc(p.agpo_category)}</span></td>
                  <td><span class="badge badge-blue">${esc(p.status)}</span></td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </div>
      </div>
    `;
    bindTabs();

    container.querySelector('#add-plan-btn').addEventListener('click', () => {
      openModal('Add Annual Procurement Plan Item', `
        <form id="plan-form" class="form-stack">
          <div class="grid-3">
            <label><span>Financial Year</span><input name="financial_year" value="2025/2026" required /></label>
            <label><span>Quarter</span><select name="quarter"><option value="Q1">Q1</option><option value="Q2">Q2</option><option value="Q3">Q3</option><option value="Q4">Q4</option></select></label>
            <label><span>Budget (KSh)</span><input type="number" name="estimated_budget" required value="300000" /></label>
          </div>
          <label><span>Item Description</span><input name="item_description" required /></label>
          <div class="grid-3">
            <label><span>Votehead</span><select name="votehead_id">${curriculum.voteheads.map((v) => `<option value="${v.id}">${esc(v.code)}</option>`).join('')}</select></label>
            <label><span>Method</span><select name="procurement_method"><option value="RFQ">RFQ</option><option value="OPEN_TENDER">OPEN_TENDER</option><option value="RESTRICTED">RESTRICTED</option><option value="LOW_VALUE">LOW_VALUE</option></select></label>
            <label><span>AGPO Target</span><select name="agpo_category"><option value="NONE">NONE</option><option value="YOUTH">YOUTH</option><option value="WOMEN">WOMEN</option><option value="PWD">PWD</option></select></label>
          </div>
          <div class="modal-actions"><button type="submit" class="btn btn-primary">Add to Annual Plan</button></div>
        </form>
      `, (body, close) => {
        body.querySelector('#plan-form').addEventListener('submit', async (e) => {
          e.preventDefault();
          try {
            await api('/api/procurement-plans', { method: 'POST', body: Object.fromEntries(new FormData(e.target).entries()) });
            toast('Procurement plan item added');
            close();
            await drawPlans();
          } catch (err) {
            toast(err.message, 'error');
          }
        });
      });
    });
  }

  async function drawDisposals() {
    const { disposals } = await api('/api/disposals');
    container.innerHTML = `
      ${tabsHtml()}
      <div class="card">
        <div class="card-header">
          <h3 class="card-title">PPADA Asset Disposal Register</h3>
          <button id="add-disp-btn" class="btn btn-primary">+ Board Obsolete Asset</button>
        </div>
        <div class="table-wrap">
          <table>
            <thead><tr><th>Asset Tag</th><th>Item</th><th>Department</th><th>Condition</th><th>Method</th><th>Reserve</th><th>Minute Ref</th><th>Status</th></tr></thead>
            <tbody>
              ${disposals.map((d) => `
                <tr>
                  <td><strong>${esc(d.asset_tag)}</strong></td>
                  <td>${esc(d.item_name)}</td>
                  <td>${esc(d.department)}</td>
                  <td>${esc(d.condition_grade)}</td>
                  <td>${esc(d.disposal_method)}</td>
                  <td>${ksh(d.reserve_price)}</td>
                  <td class="muted">${esc(d.disposal_committee_min)}</td>
                  <td><span class="badge badge-gold">${esc(d.status)}</span></td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </div>
      </div>
    `;
    bindTabs();

    container.querySelector('#add-disp-btn').addEventListener('click', () => {
      openModal('Board Asset for PPADA Disposal', `
        <form id="disp-form" class="form-stack">
          <div class="grid-2">
            <label><span>Asset Tag</span><input name="asset_tag" required placeholder="AST-2019-..." /></label>
            <label><span>Item Name</span><input name="item_name" required /></label>
          </div>
          <div class="grid-3">
            <label><span>Department</span><input name="department" required /></label>
            <label><span>Condition</span><input name="condition_grade" value="UNSERVICEABLE" required /></label>
            <label><span>Method</span><select name="disposal_method"><option value="PUBLIC_AUCTION">PUBLIC_AUCTION</option><option value="TENDER">TENDER</option><option value="TRANSFER">TRANSFER</option><option value="DESTRUCTION">DESTRUCTION</option></select></label>
          </div>
          <div class="grid-2">
            <label><span>Reserve Price (KSh)</span><input type="number" name="reserve_price" value="5000" /></label>
            <label><span>Disposal Committee Minute</span><input name="disposal_committee_min" placeholder="BOM-DISP-..." /></label>
          </div>
          <div class="modal-actions"><button type="submit" class="btn btn-primary">Record Asset</button></div>
        </form>
      `, (body, close) => {
        body.querySelector('#disp-form').addEventListener('submit', async (e) => {
          e.preventDefault();
          try {
            await api('/api/disposals', { method: 'POST', body: Object.fromEntries(new FormData(e.target).entries()) });
            toast('Asset recorded for disposal');
            close();
            await drawDisposals();
          } catch (err) {
            toast(err.message, 'error');
          }
        });
      });
    });
  }

  await draw();
}
