import { api, ksh, esc } from '../api.js';

export async function renderDashboard(container, { navigate }) {
  const data = await api('/api/dashboard');
  const p = data.school_profile;
  const st = data.students;
  const sf = data.staff;
  const fin = data.finance;
  const agpo = data.procurement.agpo;

  const tpadPct = sf.tpad_total > 0 ? Math.round((sf.tpad_completed / sf.tpad_total) * 100) : 0;
  const agpoClass = agpo.agpo_percentage >= 30 ? '' : 'danger';

  container.innerHTML = `
    <div class="kpi-grid">
      <div class="card">
        <div class="kpi-label">Active Senior Learners</div>
        <div class="kpi-value">${st.total_active}</div>
        <div class="kpi-sub">${esc(p.pathway_classification)} Pathway · ${esc(p.accommodation_type)}</div>
      </div>
      <div class="card">
        <div class="kpi-label">Staffing (TSC & BOM)</div>
        <div class="kpi-value">${sf.tsc_active} TSC · ${sf.bom_active} BOM</div>
        <div class="kpi-sub">Term ${p.current_term} TPAD Compliance: <strong>${tpadPct}%</strong> (${sf.tpad_completed}/${sf.tpad_total})</div>
      </div>
      <div class="card">
        <div class="kpi-label">FDSE Capitation & Boarding</div>
        <div class="kpi-value">${ksh(fin.capitation_received)}</div>
        <div class="kpi-sub">Parent Fees Paid: ${ksh(fin.total_parent_paid)}</div>
      </div>
      <div class="card">
        <div class="kpi-label">AGPO 30% Procurement</div>
        <div class="kpi-value">${agpo.agpo_percentage}%</div>
        <div class="progress-track" style="margin:6px 0">
          <div class="progress-fill ${agpoClass}" style="width:${Math.min(100, agpo.agpo_percentage)}%"></div>
        </div>
        <div class="kpi-sub">${ksh(agpo.agpo_awarded)} of ${ksh(agpo.total_awarded)} awarded (${agpo.compliant ? 'Compliant ≥ 30%' : 'Below 30% target'})</div>
      </div>
    </div>

    <div class="grid-2">
      <div class="card">
        <div class="card-header">
          <h3 class="card-title">Enrollment by KICD Senior School Pathway</h3>
          <button class="btn btn-sm btn-secondary" data-nav="students">Open Students</button>
        </div>
        <div class="form-stack">
          ${st.by_pathway.map((pw) => {
            const pct = st.total_active > 0 ? Math.round((pw.student_count / st.total_active) * 100) : 0;
            return `
              <div>
                <div style="display:flex;justify-content:space-between;font-size:13px;margin-bottom:4px">
                  <strong>${esc(pw.name)}</strong>
                  <span>${pw.student_count} learners (${pct}%)</span>
                </div>
                <div class="progress-track"><div class="progress-fill" style="width:${pct}%"></div></div>
              </div>
            `;
          }).join('')}
        </div>
        <hr style="border:none;border-top:1px solid var(--border);margin:14px 0" />
        <div style="display:flex;gap:10px;flex-wrap:wrap">
          ${st.by_grade.map((g) => `<span class="badge badge-blue">Grade ${g.grade}: ${g.count}</span>`).join('')}
        </div>
      </div>

      <div class="card">
        <div class="card-header">
          <h3 class="card-title">PPADA 2015 Tender Pipeline & AGPO Breakdown</h3>
          <button class="btn btn-sm btn-secondary" data-nav="tenders">Open Tenders</button>
        </div>
        <div style="display:flex;gap:8px;flex-wrap:wrap;margin-bottom:14px">
          ${data.procurement.by_status.map((t) => `<span class="badge badge-neutral">${esc(t.status)}: ${t.count} (${ksh(t.value)})</span>`).join('')}
        </div>
        <div class="grid-3">
          <div style="background:var(--surface-alt);padding:10px;border-radius:8px">
            <div class="muted">Youth (AGPO)</div>
            <strong>${ksh(agpo.breakdown.youth)}</strong>
          </div>
          <div style="background:var(--surface-alt);padding:10px;border-radius:8px">
            <div class="muted">Women (AGPO)</div>
            <strong>${ksh(agpo.breakdown.women)}</strong>
          </div>
          <div style="background:var(--surface-alt);padding:10px;border-radius:8px">
            <div class="muted">PWDs (AGPO)</div>
            <strong>${ksh(agpo.breakdown.pwd)}</strong>
          </div>
        </div>
      </div>
    </div>

    <div class="card">
      <div class="card-header">
        <h3 class="card-title">Recent Governance & Compliance Audit Trail</h3>
        <span class="badge badge-emerald">KNEC ${esc(p.knec_centre_code)} · NEMIS ${esc(p.nemis_code)}</span>
      </div>
      <div class="table-wrap">
        <table>
          <thead><tr><th>Timestamp</th><th>Actor</th><th>Action</th><th>Entity</th><th>Details</th></tr></thead>
          <tbody>
            ${data.recent_audits.map((a) => `
              <tr>
                <td class="muted">${esc(a.created_at)}</td>
                <td><strong>${esc(a.username)}</strong></td>
                <td><span class="badge badge-neutral">${esc(a.action)}</span></td>
                <td>${esc(a.entity_type)} #${esc(a.entity_id)}</td>
                <td>${esc(a.details)}</td>
              </tr>
            `).join('')}
          </tbody>
        </table>
      </div>
    </div>
  `;

  container.querySelectorAll('[data-nav]').forEach((btn) => {
    btn.addEventListener('click', () => navigate(btn.dataset.nav));
  });
}
