import { api, ksh, esc, openModal, toast } from '../api.js';

export async function renderStudents(container) {
  let activeTab = 'directory';
  let curriculum = await api('/api/curriculum');

  async function draw() {
    if (activeTab === 'directory') {
      await drawDirectory();
    } else {
      await drawFinance();
    }
  }

  async function drawDirectory(filters = {}) {
    const qs = new URLSearchParams(filters).toString();
    const { students } = await api(`/api/students${qs ? '?' + qs : ''}`);

    container.innerHTML = `
      <div class="tabs">
        <button class="tab-btn active" data-tab="directory">Learner Directory & Placement</button>
        <button class="tab-btn" data-tab="finance">FDSE Capitation & MoE Votehead Fees</button>
      </div>

      <div class="card">
        <div class="card-header">
          <div class="toolbar">
            <input id="stu-search" type="search" placeholder="Search name, ADM, KNEC No, UPI..." value="${esc(filters.search || '')}" />
            <select id="stu-grade">
              <option value="">All Grades</option>
              <option value="10" ${filters.grade === '10' ? 'selected' : ''}>Grade 10</option>
              <option value="11" ${filters.grade === '11' ? 'selected' : ''}>Grade 11</option>
              <option value="12" ${filters.grade === '12' ? 'selected' : ''}>Grade 12</option>
            </select>
            <select id="stu-pathway">
              <option value="">All Pathways</option>
              ${curriculum.pathways.map((p) => `<option value="${p.id}" ${String(filters.pathway_id) === String(p.id) ? 'selected' : ''}>${esc(p.code)}</option>`).join('')}
            </select>
            <button id="stu-filter-btn" class="btn btn-secondary">Filter</button>
          </div>
          <div class="toolbar">
            <button id="nemis-export-btn" class="btn btn-secondary">Export NEMIS CSV</button>
            <button id="admit-student-btn" class="btn btn-primary">+ Admit Grade 10 Learner</button>
          </div>
        </div>

        <div class="table-wrap">
          <table>
            <thead>
              <tr>
                <th>ADM No.</th>
                <th>KNEC Assessment No. / UPI</th>
                <th>Learner Name</th>
                <th>Grade & Stream</th>
                <th>Pathway & Track</th>
                <th>KJSEA Composite</th>
                <th>Subjects</th>
                <th>Boarding</th>
                <th>Actions</th>
              </tr>
            </thead>
            <tbody>
              ${students.map((s) => `
                <tr>
                  <td><strong>${esc(s.admission_no)}</strong></td>
                  <td>
                    <div>${esc(s.knec_assessment_no)}</div>
                    <div class="muted">${esc(s.nemis_upi)}</div>
                  </td>
                  <td><strong>${esc(s.full_name)}</strong><div class="muted">${esc(s.guardian_name)} (${esc(s.guardian_phone)})</div></td>
                  <td>Grade ${s.grade} · ${esc(s.stream)}</td>
                  <td><span class="badge badge-emerald">${esc(s.pathway_code)}</span><div class="muted">${esc(s.track_name)}</div></td>
                  <td><strong>${s.placement_composite}%</strong></td>
                  <td><span class="badge ${s.subject_count === 7 ? 'badge-blue' : 'badge-danger'}">${s.subject_count} / 7</span></td>
                  <td><span class="badge badge-neutral">${esc(s.boarding_status)}</span></td>
                  <td><button class="btn btn-sm btn-secondary view-stu-btn" data-id="${s.id}">Dossier</button></td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </div>
      </div>
    `;

    bindTabs();
    container.querySelector('#stu-filter-btn').addEventListener('click', () => {
      drawDirectory({
        search: container.querySelector('#stu-search').value.trim(),
        grade: container.querySelector('#stu-grade').value,
        pathway_id: container.querySelector('#stu-pathway').value
      });
    });

    container.querySelector('#nemis-export-btn').addEventListener('click', async () => {
      try {
        const csv = await api('/api/students/export/nemis', { rawText: true });
        const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
        const url = URL.createObjectURL(blob);
        const a = document.createElement('a');
        a.href = url;
        a.download = 'nemis_senior_school_learners.csv';
        a.click();
        URL.revokeObjectURL(url);
        toast('NEMIS learner register exported');
      } catch (err) {
        toast(err.message, 'error');
      }
    });

    container.querySelector('#admit-student-btn').addEventListener('click', openAdmitModal);
    container.querySelectorAll('.view-stu-btn').forEach((btn) => {
      btn.addEventListener('click', () => openStudentDossier(btn.dataset.id));
    });
  }

  function openAdmitModal() {
    const enabledPathways = curriculum.pathways.filter((p) => p.enabled === 1);
    const coreSubjects = curriculum.learning_areas.filter((la) => la.is_compulsory === 1);

    openModal('Grade 10 Placement & 7-Subject KICD Enrollment', `
      <form id="admit-form" class="form-stack">
        <div class="alert alert-emerald">
          KICD Senior School rule: Every learner enrolls in <strong>4 Compulsory Core</strong> subjects (English, Kiswahili/KSL, Core/Essential Maths, CSL) + <strong>3 Pathway Electives</strong> = 7 subjects.
        </div>
        <div class="grid-3">
          <label><span>Admission No.</span><input name="admission_no" required placeholder="ADM-2026-099" /></label>
          <label><span>KNEC Assessment No.</span><input name="knec_assessment_no" required placeholder="KNEC-G3-2019-99001" /></label>
          <label><span>NEMIS UPI</span><input name="nemis_upi" required placeholder="UPI-KE-909901" /></label>
        </div>
        <div class="grid-3">
          <label><span>Full Name</span><input name="full_name" required placeholder="e.g. Kamau Peter Njoroge" /></label>
          <label><span>Gender</span><select name="gender"><option value="M">Male</option><option value="F">Female</option></select></label>
          <label><span>Date of Birth</span><input type="date" name="dob" required value="2010-05-15" /></label>
        </div>
        <div class="grid-3">
          <label><span>Grade</span><select name="grade"><option value="10">Grade 10</option><option value="11">Grade 11</option><option value="12">Grade 12</option></select></label>
          <label><span>Stream</span><input name="stream" required value="10 North" /></label>
          <label><span>Boarding Status</span><select name="boarding_status"><option value="BOARDER">BOARDER</option><option value="DAY">DAY (FDSE Zero Tuition)</option></select></label>
        </div>
        <div class="grid-2">
          <label><span>KJSEA Score (60% weight)</span><input type="number" step="0.1" min="0" max="100" name="kjsea_score" value="78" required /></label>
          <label><span>Junior School SBA (40% weight)</span><input type="number" step="0.1" min="0" max="100" name="js_sba_score" value="82" required /></label>
        </div>
        <div class="grid-2">
          <label><span>Guardian Name</span><input name="guardian_name" required placeholder="Parent / Guardian" /></label>
          <label><span>Guardian Phone</span><input name="guardian_phone" required placeholder="+2547..." /></label>
        </div>
        <div class="grid-2">
          <label>
            <span>Pathway</span>
            <select name="pathway_id" id="admit-pathway">
              ${enabledPathways.map((p) => `<option value="${p.id}">${esc(p.name)}</option>`).join('')}
            </select>
          </label>
          <label>
            <span>Track</span>
            <select name="track_id" id="admit-track"></select>
          </label>
        </div>
        <div>
          <div style="font-size:12.5px;font-weight:700;margin-bottom:6px">4 Compulsory Core Subjects</div>
          <div id="core-picker" class="subject-picker"></div>
        </div>
        <div>
          <div style="font-size:12.5px;font-weight:700;margin-bottom:6px">3 Pathway Elective Subjects</div>
          <div id="elective-picker" class="subject-picker"></div>
        </div>
        <div id="admit-err" class="alert alert-danger hidden"></div>
        <div class="modal-actions">
          <button type="submit" class="btn btn-primary">Admit Learner & Lock 7 Subjects</button>
        </div>
      </form>
    `, (body, close) => {
      const pwSelect = body.querySelector('#admit-pathway');
      const trSelect = body.querySelector('#admit-track');
      const coreBox = body.querySelector('#core-picker');
      const elecBox = body.querySelector('#elective-picker');

      function refreshTracksAndSubjects() {
        const pid = Number(pwSelect.value);
        const pw = curriculum.pathways.find((x) => x.id === pid);
        const tracks = curriculum.tracks.filter((t) => t.pathway_id === pid);
        trSelect.innerHTML = tracks.map((t) => `<option value="${t.id}">${esc(t.name)}</option>`).join('');

        coreBox.innerHTML = coreSubjects.map((la) => {
          const autoCheck =
            la.code === 'ENG' ||
            la.code === 'KIS' ||
            la.code === 'CSL' ||
            (pw.code === 'STEM' && la.code === 'MAT_CORE') ||
            (pw.code !== 'STEM' && la.code === 'MAT_ESS');
          return `<label class="check-chip"><input type="checkbox" name="la" value="${la.id}" ${autoCheck ? 'checked' : ''} /> <span>${esc(la.name)}</span></label>`;
        }).join('');

        const electives = curriculum.learning_areas.filter((la) => la.pathway_id === pid);
        elecBox.innerHTML = electives.map((la, i) =>
          `<label class="check-chip"><input type="checkbox" name="la" value="${la.id}" ${i < 3 ? 'checked' : ''} /> <span>${esc(la.name)}</span></label>`
        ).join('');
      }

      pwSelect.addEventListener('change', refreshTracksAndSubjects);
      refreshTracksAndSubjects();

      body.querySelector('#admit-form').addEventListener('submit', async (e) => {
        e.preventDefault();
        const fd = new FormData(e.target);
        const payload = Object.fromEntries(fd.entries());
        payload.learning_area_ids = Array.from(body.querySelectorAll('input[name="la"]:checked')).map((c) => Number(c.value));
        const errBox = body.querySelector('#admit-err');
        errBox.classList.add('hidden');
        try {
          await api('/api/students', { method: 'POST', body: payload });
          toast('Learner admitted with validated 7 KICD subjects');
          close();
          await drawDirectory();
        } catch (err) {
          errBox.textContent = err.message;
          errBox.classList.remove('hidden');
        }
      });
    });
  }

  async function openStudentDossier(studentId) {
    const data = await api(`/api/students/${studentId}`);
    const s = data.student;
    openModal(`Learner Dossier — ${s.full_name}`, `
      <div class="grid-2" style="margin-bottom:14px">
        <div class="card" style="margin:0">
          <div class="muted">KNEC & NEMIS Identity</div>
          <div><strong>ADM:</strong> ${esc(s.admission_no)}</div>
          <div><strong>KNEC No.:</strong> ${esc(s.knec_assessment_no)}</div>
          <div><strong>NEMIS UPI:</strong> ${esc(s.nemis_upi)}</div>
          <div><strong>KJSEA Composite:</strong> ${s.placement_composite}% (KJSEA ${s.kjsea_score}% · JS SBA ${s.js_sba_score}%)</div>
        </div>
        <div class="card" style="margin:0">
          <div class="muted">Pathway & Accommodation</div>
          <div><strong>Grade/Stream:</strong> Grade ${s.grade} · ${esc(s.stream)}</div>
          <div><strong>Pathway:</strong> ${esc(s.pathway_name)}</div>
          <div><strong>Track:</strong> ${esc(s.track_name)}</div>
          <div><strong>Status:</strong> ${esc(s.boarding_status)} · Capitation ${s.capitation_eligible ? 'Eligible' : 'No'}</div>
        </div>
      </div>

      <div class="card">
        <h4 style="margin:0 0 8px">Enrolled KICD Learning Areas (${data.subjects.length}/7)</h4>
        <div style="display:flex;gap:8px;flex-wrap:wrap">
          ${data.subjects.map((sub) => `
            <span class="badge ${sub.subject_role === 'CORE' ? 'badge-emerald' : 'badge-blue'}">
              ${esc(sub.subject_role)}: ${esc(sub.name)}
            </span>
          `).join('')}
        </div>
      </div>

      <div class="card">
        <h4 style="margin:0 0 8px">MoE Votehead Fee & Capitation Ledger</h4>
        <div class="table-wrap">
          <table>
            <thead><tr><th>Term</th><th>Votehead</th><th>Billed</th><th>FDSE Capitation</th><th>Paid</th><th>Receipt</th></tr></thead>
            <tbody>
              ${data.fee_ledgers.length ? data.fee_ledgers.map((l) => `
                <tr>
                  <td>T${l.term} ${l.academic_year}</td>
                  <td>${esc(l.votehead_name)}</td>
                  <td>${ksh(l.billed_amount)}</td>
                  <td>${ksh(l.capitation_credited)}</td>
                  <td>${ksh(l.paid_amount)}</td>
                  <td>${esc(l.receipt_no)}</td>
                </tr>
              `).join('') : '<tr><td colspan="6" class="muted">No ledger transactions yet</td></tr>'}
            </tbody>
          </table>
        </div>
      </div>
    `);
  }

  async function drawFinance() {
    const data = await api('/api/finance/fees');
    const { students } = await api('/api/students');

    container.innerHTML = `
      <div class="tabs">
        <button class="tab-btn" data-tab="directory">Learner Directory & Placement</button>
        <button class="tab-btn active" data-tab="finance">FDSE Capitation & MoE Votehead Fees</button>
      </div>

      <div class="grid-2">
        <div class="card">
          <div class="card-header">
            <h3 class="card-title">FDSE Capitation Tranches (MoE)</h3>
            <button id="add-cap-btn" class="btn btn-sm btn-primary">+ Record Tranche</button>
          </div>
          <div class="table-wrap">
            <table>
              <thead><tr><th>Term</th><th>Tranche</th><th>Split</th><th>Learners</th><th>Disbursed</th><th>Ref</th></tr></thead>
              <tbody>
                ${data.capitation_tranches.map((t) => `
                  <tr>
                    <td>T${t.term} ${t.academic_year}</td>
                    <td>${esc(t.tranche_label)}</td>
                    <td>${t.percentage_split}%</td>
                    <td>${t.expected_learners}</td>
                    <td><strong>${ksh(t.amount_disbursed)}</strong></td>
                    <td class="muted">${esc(t.reference_no)}</td>
                  </tr>
                `).join('')}
              </tbody>
            </table>
          </div>
        </div>

        <div class="card">
          <div class="card-header">
            <h3 class="card-title">MoE Standard Voteheads (Annual/Learner)</h3>
          </div>
          <div class="table-wrap">
            <table>
              <thead><tr><th>Code</th><th>Votehead</th><th>Category</th><th>Capitation/Yr</th></tr></thead>
              <tbody>
                ${data.voteheads.map((v) => `
                  <tr>
                    <td><strong>${esc(v.code)}</strong></td>
                    <td>${esc(v.name)}</td>
                    <td><span class="badge badge-neutral">${esc(v.category)}</span></td>
                    <td>${ksh(v.annual_capitation_per_learner)}</td>
                  </tr>
                `).join('')}
              </tbody>
            </table>
          </div>
        </div>
      </div>

      <div class="card">
        <div class="card-header">
          <h3 class="card-title">Recent Fee & Capitation Ledger Entries</h3>
          <button id="add-fee-btn" class="btn btn-sm btn-primary">+ Record Payment</button>
        </div>
        <div class="table-wrap">
          <table>
            <thead><tr><th>Learner</th><th>Votehead</th><th>Billed</th><th>Capitation</th><th>Paid</th><th>Method / Receipt</th></tr></thead>
            <tbody>
              ${data.ledgers.map((l) => `
                <tr>
                  <td><strong>${esc(l.full_name)}</strong> <span class="muted">(${esc(l.admission_no)})</span></td>
                  <td>${esc(l.votehead_name)}</td>
                  <td>${ksh(l.billed_amount)}</td>
                  <td>${ksh(l.capitation_credited)}</td>
                  <td><strong>${ksh(l.paid_amount)}</strong></td>
                  <td>${esc(l.payment_method)} · ${esc(l.receipt_no)}</td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </div>
      </div>
    `;

    bindTabs();

    container.querySelector('#add-fee-btn').addEventListener('click', () => {
      openModal('Record Fee Payment by MoE Votehead', `
        <form id="fee-pay-form" class="form-stack">
          <label><span>Learner</span><select name="student_id">${students.map((s) => `<option value="${s.id}">${esc(s.admission_no)} — ${esc(s.full_name)}</option>`).join('')}</select></label>
          <div class="grid-2">
            <label><span>Votehead</span><select name="votehead_id">${data.voteheads.map((v) => `<option value="${v.id}">${esc(v.name)}</option>`).join('')}</select></label>
            <label><span>Payment Method</span><select name="payment_method"><option value="MPESA">M-Pesa Paybill</option><option value="BANK">Bank Deposit</option><option value="BURSARY">County/CDF Bursary</option></select></label>
          </div>
          <div class="grid-3">
            <label><span>Billed (KSh)</span><input type="number" name="billed_amount" value="18500" /></label>
            <label><span>Paid (KSh)</span><input type="number" name="paid_amount" required value="18500" /></label>
            <label><span>Receipt No.</span><input name="receipt_no" required placeholder="RCP-2026-..." /></label>
          </div>
          <div class="modal-actions"><button type="submit" class="btn btn-primary">Save Receipt</button></div>
        </form>
      `, (body, close) => {
        body.querySelector('#fee-pay-form').addEventListener('submit', async (e) => {
          e.preventDefault();
          try {
            await api('/api/finance/payments', { method: 'POST', body: Object.fromEntries(new FormData(e.target).entries()) });
            toast('Fee payment recorded');
            close();
            await drawFinance();
          } catch (err) {
            toast(err.message, 'error');
          }
        });
      });
    });

    container.querySelector('#add-cap-btn').addEventListener('click', () => {
      openModal('Record MoE FDSE Capitation Tranche', `
        <form id="cap-form" class="form-stack">
          <div class="grid-3">
            <label><span>Year</span><input type="number" name="academic_year" value="2026" /></label>
            <label><span>Term</span><select name="term"><option value="1">Term 1</option><option value="2">Term 2</option><option value="3">Term 3</option></select></label>
            <label><span>Split %</span><input type="number" name="percentage_split" value="30" /></label>
          </div>
          <label><span>Tranche Label</span><input name="tranche_label" required value="Term 2 FDSE Capitation (30% Tranche)" /></label>
          <div class="grid-3">
            <label><span>Learners</span><input type="number" name="expected_learners" value="${students.length}" /></label>
            <label><span>Amount (KSh)</span><input type="number" name="amount_disbursed" required value="53385" /></label>
            <label><span>MoE Ref No.</span><input name="reference_no" required placeholder="MOE-FDSE-2026-..." /></label>
          </div>
          <div class="modal-actions"><button type="submit" class="btn btn-primary">Save Tranche</button></div>
        </form>
      `, (body, close) => {
        body.querySelector('#cap-form').addEventListener('submit', async (e) => {
          e.preventDefault();
          try {
            await api('/api/finance/capitation', { method: 'POST', body: Object.fromEntries(new FormData(e.target).entries()) });
            toast('Capitation tranche recorded');
            close();
            await drawFinance();
          } catch (err) {
            toast(err.message, 'error');
          }
        });
      });
    });
  }

  function bindTabs() {
    container.querySelectorAll('.tab-btn').forEach((btn) => {
      btn.addEventListener('click', () => {
        activeTab = btn.dataset.tab;
        draw();
      });
    });
  }

  await draw();
}
