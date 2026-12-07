import { api, esc, openModal, toast } from '../api.js';

export async function renderStaff(container) {
  let activeTab = 'directory';

  async function draw() {
    if (activeTab === 'directory') await drawDirectory();
    else if (activeTab === 'tpad') await drawTpad();
    else await drawBomAndLeaves();
  }

  function tabsHtml() {
    return `
      <div class="tabs">
        <button class="tab-btn ${activeTab === 'directory' ? 'active' : ''}" data-tab="directory">TSC Teachers & BOM Support Staff</button>
        <button class="tab-btn ${activeTab === 'tpad' ? 'active' : ''}" data-tab="tpad">TSC TPAD Appraisals</button>
        <button class="tab-btn ${activeTab === 'bom' ? 'active' : ''}" data-tab="bom">BOM Governance & Leave Requests</button>
      </div>
    `;
  }

  function bindTabs() {
    container.querySelectorAll('.tab-btn').forEach((b) => {
      b.addEventListener('click', () => { activeTab = b.dataset.tab; draw(); });
    });
  }

  async function drawDirectory(empFilter = '') {
    const { staff } = await api(`/api/staff${empFilter ? '?employment_type=' + empFilter : ''}`);
    container.innerHTML = `
      ${tabsHtml()}
      <div class="card">
        <div class="card-header">
          <div class="toolbar">
            <select id="emp-filter">
              <option value="">All Workforce (TSC + BOM)</option>
              <option value="TSC" ${empFilter === 'TSC' ? 'selected' : ''}>TSC Teaching & Admin Staff</option>
              <option value="BOM" ${empFilter === 'BOM' ? 'selected' : ''}>BOM Support Staff</option>
            </select>
          </div>
          <button id="add-staff-btn" class="btn btn-primary">+ Add Staff Member</button>
        </div>
        <div class="table-wrap">
          <table>
            <thead><tr><th>Code</th><th>Type</th><th>TSC No. / Contract</th><th>Full Name</th><th>Role & Dept</th><th>Qualified Learning Areas</th><th>Load</th><th>Votehead</th></tr></thead>
            <tbody>
              ${staff.map((st) => `
                <tr>
                  <td><strong>${esc(st.staff_code)}</strong></td>
                  <td><span class="badge ${st.employment_type === 'TSC' ? 'badge-emerald' : 'badge-gold'}">${esc(st.employment_type)}</span></td>
                  <td>${esc(st.tsc_number || st.contract_ref)}</td>
                  <td><strong>${esc(st.full_name)}</strong><div class="muted">${esc(st.phone)}</div></td>
                  <td>${esc(st.role_title)}<div class="muted">${esc(st.department)}</div></td>
                  <td class="muted">${esc(st.qualified_subjects || 'Support / Non-Teaching')}</td>
                  <td>${st.weekly_lesson_load ? st.weekly_lesson_load + ' lessons/wk' : '—'}</td>
                  <td><span class="badge badge-neutral">${esc(st.salary_votehead)}</span></td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </div>
      </div>
    `;
    bindTabs();

    container.querySelector('#emp-filter').addEventListener('change', (e) => drawDirectory(e.target.value));
    container.querySelector('#add-staff-btn').addEventListener('click', () => {
      openModal('Register TSC or BOM Staff Member', `
        <form id="staff-form" class="form-stack">
          <div class="grid-3">
            <label><span>Staff Code</span><input name="staff_code" required placeholder="STF-020" /></label>
            <label><span>Employer</span><select name="employment_type"><option value="TSC">TSC (Teachers Service Commission)</option><option value="BOM">BOM (Board of Management)</option></select></label>
            <label><span>Gender</span><select name="gender"><option value="F">Female</option><option value="M">Male</option></select></label>
          </div>
          <div class="grid-2">
            <label><span>TSC Number (if TSC)</span><input name="tsc_number" placeholder="TSC-771204" /></label>
            <label><span>BOM Contract Ref (if BOM)</span><input name="contract_ref" placeholder="BOM-SUP-2026-01" /></label>
          </div>
          <div class="grid-2">
            <label><span>Full Name</span><input name="full_name" required /></label>
            <label><span>Phone</span><input name="phone" required placeholder="+2547..." /></label>
          </div>
          <div class="grid-2">
            <label><span>Role Title</span><input name="role_title" required placeholder="e.g. Subject Teacher / Lab Tech" /></label>
            <label><span>Department</span><input name="department" required placeholder="e.g. STEM / Catering" /></label>
          </div>
          <div class="grid-2">
            <label><span>Qualified Learning Areas</span><input name="qualified_subjects" placeholder="e.g. Physics, Aviation" /></label>
            <label><span>Weekly Lesson Load</span><input type="number" name="weekly_lesson_load" value="22" /></label>
          </div>
          <div class="modal-actions"><button type="submit" class="btn btn-primary">Save Staff Record</button></div>
        </form>
      `, (body, close) => {
        body.querySelector('#staff-form').addEventListener('submit', async (e) => {
          e.preventDefault();
          try {
            await api('/api/staff', { method: 'POST', body: Object.fromEntries(new FormData(e.target).entries()) });
            toast('Staff member registered');
            close();
            await drawDirectory();
          } catch (err) {
            toast(err.message, 'error');
          }
        });
      });
    });
  }

  async function drawTpad() {
    const [{ appraisals }, { staff }] = await Promise.all([api('/api/tpad'), api('/api/staff?employment_type=TSC')]);
    container.innerHTML = `
      ${tabsHtml()}
      <div class="card">
        <div class="card-header">
          <div>
            <h3 class="card-title">TSC Teacher Performance Appraisal & Development (TPAD)</h3>
            <p class="muted">Mandatory termly lesson observations, CPD hours, target scoring & KNEC CBA compliance auditing.</p>
          </div>
          <button id="upsert-tpad-btn" class="btn btn-primary">+ Record / Update TPAD</button>
        </div>
        <div class="table-wrap">
          <table>
            <thead><tr><th>Teacher / Admin</th><th>TSC No.</th><th>Term</th><th>Lesson Obs.</th><th>CPD Hrs</th><th>Targets Score</th><th>Status</th><th>Remarks</th></tr></thead>
            <tbody>
              ${appraisals.map((tp) => `
                <tr>
                  <td><strong>${esc(tp.full_name)}</strong><div class="muted">${esc(tp.role_title)}</div></td>
                  <td>${esc(tp.tsc_number)}</td>
                  <td>T${tp.term} ${tp.academic_year}</td>
                  <td>${tp.lesson_observations_count}</td>
                  <td>${tp.cpd_hours} hrs</td>
                  <td><strong>${tp.targets_met_score}%</strong></td>
                  <td><span class="badge ${tp.status === 'SUBMITTED_TSC' ? 'badge-emerald' : 'badge-gold'}">${esc(tp.status)}</span></td>
                  <td class="muted">${esc(tp.appraiser_remarks)}</td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </div>
      </div>
    `;
    bindTabs();

    container.querySelector('#upsert-tpad-btn').addEventListener('click', () => {
      openModal('Record TSC TPAD Appraisal', `
        <form id="tpad-form" class="form-stack">
          <div class="grid-3">
            <label><span>TSC Teacher</span><select name="staff_id">${staff.map((s) => `<option value="${s.id}">${esc(s.full_name)} (${esc(s.tsc_number)})</option>`).join('')}</select></label>
            <label><span>Year</span><input type="number" name="academic_year" value="2026" /></label>
            <label><span>Term</span><select name="term"><option value="1">Term 1</option><option value="2">Term 2</option><option value="3">Term 3</option></select></label>
          </div>
          <div class="grid-3">
            <label><span>Lesson Observations</span><input type="number" name="lesson_observations_count" value="2" /></label>
            <label><span>CPD Hours</span><input type="number" step="0.5" name="cpd_hours" value="10" /></label>
            <label><span>Targets Met (%)</span><input type="number" step="0.5" name="targets_met_score" value="85" /></label>
          </div>
          <div class="grid-2">
            <label><span>Status</span><select name="status"><option value="SELF_ASSESSED">SELF_ASSESSED</option><option value="OBSERVED">OBSERVED</option><option value="SUBMITTED_TSC">SUBMITTED_TSC</option></select></label>
            <label><span>Appraiser Remarks</span><input name="appraiser_remarks" value="CBC lesson plans & SBA rubrics verified" /></label>
          </div>
          <div class="modal-actions"><button type="submit" class="btn btn-primary">Save TPAD</button></div>
        </form>
      `, (body, close) => {
        body.querySelector('#tpad-form').addEventListener('submit', async (e) => {
          e.preventDefault();
          try {
            await api('/api/tpad', { method: 'POST', body: Object.fromEntries(new FormData(e.target).entries()) });
            toast('TPAD appraisal updated');
            close();
            await drawTpad();
          } catch (err) {
            toast(err.message, 'error');
          }
        });
      });
    });
  }

  async function drawBomAndLeaves() {
    const [{ members }, { leaves }, { staff }] = await Promise.all([api('/api/bom'), api('/api/leaves'), api('/api/staff')]);
    container.innerHTML = `
      ${tabsHtml()}
      <div class="grid-2">
        <div class="card">
          <div class="card-header">
            <h3 class="card-title">Board of Management (BOM) Roster</h3>
            <button id="add-bom-btn" class="btn btn-sm btn-primary">+ Add BOM Member</button>
          </div>
          <div class="table-wrap">
            <table>
              <thead><tr><th>Name</th><th>Role</th><th>Committee</th><th>Term</th></tr></thead>
              <tbody>
                ${members.map((m) => `
                  <tr>
                    <td><strong>${esc(m.full_name)}</strong><div class="muted">${esc(m.phone)}</div></td>
                    <td>${esc(m.role_title)}</td>
                    <td><span class="badge badge-blue">${esc(m.committee)}</span></td>
                    <td class="muted">${esc(m.term_start)} to ${esc(m.term_end)}</td>
                  </tr>
                `).join('')}
              </tbody>
            </table>
          </div>
        </div>

        <div class="card">
          <div class="card-header">
            <h3 class="card-title">Staff Leave Applications</h3>
            <button id="req-leave-btn" class="btn btn-sm btn-primary">+ Request Leave</button>
          </div>
          <div class="table-wrap">
            <table>
              <thead><tr><th>Staff</th><th>Type</th><th>Dates</th><th>Status</th><th>Action</th></tr></thead>
              <tbody>
                ${leaves.map((l) => `
                  <tr>
                    <td><strong>${esc(l.full_name)}</strong><div class="muted">${esc(l.reason)}</div></td>
                    <td>${esc(l.leave_type)} (${l.days_requested}d)</td>
                    <td class="muted">${esc(l.start_date)} → ${esc(l.end_date)}</td>
                    <td><span class="badge ${l.status === 'APPROVED' ? 'badge-emerald' : (l.status === 'REJECTED' ? 'badge-danger' : 'badge-gold')}">${esc(l.status)}</span></td>
                    <td>
                      ${l.status === 'PENDING' ? `
                        <button class="btn btn-sm btn-primary approve-leave" data-id="${l.id}">Approve</button>
                        <button class="btn btn-sm btn-danger reject-leave" data-id="${l.id}">Reject</button>
                      ` : esc(l.approved_by || '—')}
                    </td>
                  </tr>
                `).join('')}
              </tbody>
            </table>
          </div>
        </div>
      </div>
    `;
    bindTabs();

    container.querySelector('#add-bom-btn').addEventListener('click', () => {
      openModal('Add Board of Management Member', `
        <form id="bom-form" class="form-stack">
          <label><span>Full Name</span><input name="full_name" required /></label>
          <div class="grid-2">
            <label><span>Role Title</span><input name="role_title" required placeholder="e.g. Community Rep" /></label>
            <label><span>Committee</span><input name="committee" required placeholder="e.g. Finance & Procurement" /></label>
          </div>
          <div class="grid-3">
            <label><span>Phone</span><input name="phone" required placeholder="+2547..." /></label>
            <label><span>Term Start</span><input type="date" name="term_start" required value="2025-01-15" /></label>
            <label><span>Term End</span><input type="date" name="term_end" required value="2028-01-14" /></label>
          </div>
          <div class="modal-actions"><button type="submit" class="btn btn-primary">Save Member</button></div>
        </form>
      `, (body, close) => {
        body.querySelector('#bom-form').addEventListener('submit', async (e) => {
          e.preventDefault();
          try {
            await api('/api/bom', { method: 'POST', body: Object.fromEntries(new FormData(e.target).entries()) });
            toast('BOM member added');
            close();
            await drawBomAndLeaves();
          } catch (err) {
            toast(err.message, 'error');
          }
        });
      });
    });

    container.querySelector('#req-leave-btn').addEventListener('click', () => {
      openModal('Submit Staff Leave Request', `
        <form id="leave-form" class="form-stack">
          <label><span>Staff Member</span><select name="staff_id">${staff.map((s) => `<option value="${s.id}">${esc(s.full_name)}</option>`).join('')}</select></label>
          <div class="grid-3">
            <label><span>Leave Type</span><select name="leave_type"><option value="ANNUAL">ANNUAL</option><option value="SICK">SICK</option><option value="STUDY">STUDY</option><option value="MATERNITY">MATERNITY</option><option value="COMPASSIONATE">COMPASSIONATE</option></select></label>
            <label><span>Start Date</span><input type="date" name="start_date" required value="2026-06-01" /></label>
            <label><span>End Date</span><input type="date" name="end_date" required value="2026-06-05" /></label>
          </div>
          <div class="grid-2">
            <label><span>Days Requested</span><input type="number" name="days_requested" value="5" required /></label>
            <label><span>Reason</span><input name="reason" required /></label>
          </div>
          <div class="modal-actions"><button type="submit" class="btn btn-primary">Submit Request</button></div>
        </form>
      `, (body, close) => {
        body.querySelector('#leave-form').addEventListener('submit', async (e) => {
          e.preventDefault();
          try {
            await api('/api/leaves', { method: 'POST', body: Object.fromEntries(new FormData(e.target).entries()) });
            toast('Leave request submitted');
            close();
            await drawBomAndLeaves();
          } catch (err) {
            toast(err.message, 'error');
          }
        });
      });
    });

    container.querySelectorAll('.approve-leave, .reject-leave').forEach((btn) => {
      btn.addEventListener('click', async () => {
        const status = btn.classList.contains('approve-leave') ? 'APPROVED' : 'REJECTED';
        try {
          await api(`/api/leaves/${btn.dataset.id}`, { method: 'PATCH', body: { status } });
          toast(`Leave ${status.toLowerCase()}`);
          await drawBomAndLeaves();
        } catch (err) {
          toast(err.message, 'error');
        }
      });
    });
  }

  await draw();
}
