import { api, esc, knecBadge, openModal, toast } from '../api.js';

export async function renderAcademics(container) {
  let activeTab = 'cba';
  const curriculum = await api('/api/curriculum');

  async function draw() {
    if (activeTab === 'cba') await drawCba();
    else if (activeTab === 'kcbe') await drawKcbe();
    else if (activeTab === 'csl') await drawCsl();
    else await drawMatrix();
  }

  function tabsHtml() {
    return `
      <div class="tabs">
        <button class="tab-btn ${activeTab === 'cba' ? 'active' : ''}" data-tab="cba">KNEC SBA & CBA Grading</button>
        <button class="tab-btn ${activeTab === 'kcbe' ? 'active' : ''}" data-tab="kcbe">15-15-70 KCBE Transcripts</button>
        <button class="tab-btn ${activeTab === 'csl' ? 'active' : ''}" data-tab="csl">Community Service Learning (CSL)</button>
        <button class="tab-btn ${activeTab === 'matrix' ? 'active' : ''}" data-tab="matrix">School Profile & KICD Matrix</button>
      </div>
    `;
  }

  function bindTabs() {
    container.querySelectorAll('.tab-btn').forEach((b) => {
      b.addEventListener('click', () => { activeTab = b.dataset.tab; draw(); });
    });
  }

  async function drawCba() {
    const { assessments } = await api('/api/assessments');
    container.innerHTML = `
      ${tabsHtml()}
      <div class="card">
        <div class="card-header">
          <div>
            <h3 class="card-title">KNEC Competency-Based Assessments (SBA Projects, Practicals, Written & Summative)</h3>
            <p class="muted">Scores automatically map to the KNEC 8-Point Scale (EE1–BE2) and feed the 15-15-70 KCBE formula.</p>
          </div>
          <button id="new-assess-btn" class="btn btn-primary">+ Create Assessment Task</button>
        </div>
        <div class="table-wrap">
          <table>
            <thead><tr><th>Title</th><th>Learning Area</th><th>Grade / Term</th><th>Type</th><th>Weight</th><th>KNEC Tool</th><th>Scored</th><th>Action</th></tr></thead>
            <tbody>
              ${assessments.map((a) => `
                <tr>
                  <td><strong>${esc(a.title)}</strong></td>
                  <td>${esc(a.learning_area_name)}</td>
                  <td>Grade ${a.grade} · T${a.term} (${a.academic_year})</td>
                  <td><span class="badge badge-blue">${esc(a.assessment_type)}</span></td>
                  <td>${a.weight_percent}%</td>
                  <td class="muted">${esc(a.knec_tool_code || 'School-Based')}</td>
                  <td>${a.scored_count} learners</td>
                  <td><button class="btn btn-sm btn-secondary score-btn" data-id="${a.id}">Record Scores</button></td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </div>
      </div>
    `;
    bindTabs();

    container.querySelector('#new-assess-btn').addEventListener('click', () => {
      openModal('Create Senior School Assessment Task', `
        <form id="assess-form" class="form-stack">
          <label><span>Title</span><input name="title" required placeholder="e.g. Grade 10 Chemistry Titration Practical SBA" /></label>
          <div class="grid-3">
            <label><span>Grade</span><select name="grade"><option value="10">Grade 10</option><option value="11">Grade 11</option><option value="12">Grade 12</option></select></label>
            <label><span>Term</span><select name="term"><option value="1">Term 1</option><option value="2">Term 2</option><option value="3">Term 3</option></select></label>
            <label><span>Academic Year</span><input type="number" name="academic_year" value="2026" /></label>
          </div>
          <div class="grid-2">
            <label><span>KICD Learning Area</span><select name="learning_area_id">${curriculum.learning_areas.map((la) => `<option value="${la.id}">${esc(la.name)}</option>`).join('')}</select></label>
            <label><span>Assessment Type</span><select name="assessment_type"><option value="SBA_PROJECT">SBA Project</option><option value="SBA_PRACTICAL">SBA Practical</option><option value="SBA_WRITTEN">SBA Written</option><option value="SUMMATIVE">Grade 12 Summative</option></select></label>
          </div>
          <div class="grid-2">
            <label><span>Max Score</span><input type="number" name="max_score" value="100" /></label>
            <label><span>KNEC Tool Code</span><input name="knec_tool_code" placeholder="KNEC-G10-..." /></label>
          </div>
          <div class="modal-actions"><button type="submit" class="btn btn-primary">Create Task</button></div>
        </form>
      `, (body, close) => {
        body.querySelector('#assess-form').addEventListener('submit', async (e) => {
          e.preventDefault();
          try {
            await api('/api/assessments', { method: 'POST', body: Object.fromEntries(new FormData(e.target).entries()) });
            toast('Assessment created');
            close();
            await drawCba();
          } catch (err) {
            toast(err.message, 'error');
          }
        });
      });
    });

    container.querySelectorAll('.score-btn').forEach((btn) => {
      btn.addEventListener('click', () => openScoreModal(btn.dataset.id));
    });
  }

  async function openScoreModal(assessmentId) {
    const data = await api(`/api/assessments/${assessmentId}/scores`);
    const a = data.assessment;

    openModal(`CBA Scores — ${a.title}`, `
      <form id="score-entry-form" class="form-stack" style="margin-bottom:16px">
        <div class="grid-3">
          <label>
            <span>Eligible Enrolled Learner</span>
            <select name="student_id" required>
              ${data.eligible_students.map((s) => `<option value="${s.id}">${esc(s.full_name)} (${esc(s.admission_no)})</option>`).join('')}
            </select>
          </label>
          <label><span>Raw Score (Max ${a.max_score})</span><input type="number" step="0.5" min="0" max="${a.max_score}" name="raw_score" required value="82" /></label>
          <label><span>Portfolio Evidence Ref</span><input name="portfolio_evidence_ref" placeholder="PORTFOLIO-..." /></label>
        </div>
        <div class="grid-2">
          <label><span>Teacher Rubric Remarks</span><input name="teacher_remarks" placeholder="Competency observation..." /></label>
          <label class="check-chip" style="align-self:end"><input type="checkbox" name="knec_uploaded" value="1" /> Uploaded to cba.knec.ac.ke</label>
        </div>
        <div class="modal-actions"><button type="submit" class="btn btn-primary">Save & Compute KNEC Band</button></div>
      </form>
      <div class="table-wrap">
        <table>
          <thead><tr><th>Learner</th><th>Score %</th><th>KNEC Level</th><th>Points (AL)</th><th>Portfolio Ref</th><th>KNEC Portal</th></tr></thead>
          <tbody>
            ${data.scores.map((sc) => `
              <tr>
                <td><strong>${esc(sc.full_name)}</strong></td>
                <td>${sc.percentage}%</td>
                <td>${knecBadge(sc.performance_level)}</td>
                <td>${sc.achievement_points} / 8</td>
                <td class="muted">${esc(sc.portfolio_evidence_ref)}</td>
                <td>${sc.knec_uploaded ? '<span class="badge badge-emerald">Uploaded</span>' : '<span class="badge badge-gold">Pending</span>'}</td>
              </tr>
            `).join('')}
          </tbody>
        </table>
      </div>
    `, (body) => {
      body.querySelector('#score-entry-form').addEventListener('submit', async (e) => {
        e.preventDefault();
        const fd = new FormData(e.target);
        const payload = Object.fromEntries(fd.entries());
        payload.knec_uploaded = !!body.querySelector('input[name="knec_uploaded"]').checked;
        try {
          const res = await api(`/api/assessments/${assessmentId}/scores`, { method: 'POST', body: payload });
          toast(`Recorded ${res.knec_band.percentage}% -> ${res.knec_band.level} (${res.knec_band.points} pts)`);
          await openScoreModal(assessmentId);
        } catch (err) {
          toast(err.message, 'error');
        }
      });
    });
  }

  async function drawKcbe() {
    const { students } = await api('/api/students');
    const firstId = students[0] ? students[0].id : null;
    container.innerHTML = `
      ${tabsHtml()}
      <div class="card">
        <div class="card-header">
          <div>
            <h3 class="card-title">15-15-70 KCBE Cumulative Certification Transcript</h3>
            <p class="muted">Grade 10 SBA (15%) + Grade 11 SBA (15%) + Grade 12 Summative (70%). Evaluated per subject on the 8-point scale (no legacy A–E aggregate).</p>
          </div>
          <select id="kcbe-student-sel">
            ${students.map((s) => `<option value="${s.id}">Grade ${s.grade} — ${esc(s.full_name)} (${esc(s.pathway_code)})</option>`).join('')}
          </select>
        </div>
        <div id="kcbe-body"></div>
      </div>
    `;
    bindTabs();

    let transcriptSeq = 0;
    async function loadTranscript(sid) {
      if (!sid) return;
      const seq = ++transcriptSeq;
      const t = await api(`/api/students/${sid}/kcbe-transcript`);
      if (seq !== transcriptSeq) return;
      document.getElementById('kcbe-body').innerHTML = `
        <div style="display:flex;gap:10px;flex-wrap:wrap;margin-bottom:12px">
          <span class="badge badge-emerald">KNEC No: ${esc(t.student.knec_assessment_no)}</span>
          <span class="badge badge-blue">Pathway: ${esc(t.student.pathway_name)}</span>
          ${t.dual_certification_eligible ? '<span class="badge badge-gold">Dual Certification Eligible (KCBE + Vocational)</span>' : ''}
        </div>
        <div class="table-wrap">
          <table>
            <thead><tr><th>Role</th><th>Learning Area</th><th>G10 SBA (15%)</th><th>G11 SBA (15%)</th><th>G12 Exam (70%)</th><th>Projected / Final %</th><th>KNEC Band</th><th>AL Points</th></tr></thead>
            <tbody>
              ${t.transcript.map((row) => {
                const k = row.kcbe;
                return `
                  <tr>
                    <td><span class="badge ${row.subject_role === 'CORE' ? 'badge-neutral' : 'badge-blue'}">${esc(row.subject_role)}</span></td>
                    <td><strong>${esc(row.name)}</strong></td>
                    <td>${k && k.g10_sba_pct != null ? k.g10_sba_pct + '%' : '—'}</td>
                    <td>${k && k.g11_sba_pct != null ? k.g11_sba_pct + '%' : '—'}</td>
                    <td>${k && k.g12_summative_pct != null ? k.g12_summative_pct + '%' : '—'}</td>
                    <td><strong>${k ? (k.final_kcbe_pct ?? k.projected_pct) + '%' : 'Pending'}</strong></td>
                    <td>${k ? knecBadge(k.performance_level) : '—'}</td>
                    <td>${k ? `${k.achievement_points} / 8` : '—'}</td>
                  </tr>
                `;
              }).join('')}
            </tbody>
          </table>
        </div>
      `;
    }

    const sel = container.querySelector('#kcbe-student-sel');
    sel.addEventListener('change', () => loadTranscript(sel.value));
    if (firstId) await loadTranscript(firstId);
  }

  async function drawCsl() {
    const [{ logbooks }, { students }] = await Promise.all([api('/api/csl-logbooks'), api('/api/students')]);
    container.innerHTML = `
      ${tabsHtml()}
      <div class="card">
        <div class="card-header">
          <div>
            <h3 class="card-title">Community Service Learning (CSL) Portfolios & Logbooks</h3>
            <p class="muted">Compulsory core subject (4 lessons/week): Citizenship, Life Skills, Action Research & Social Entrepreneurship.</p>
          </div>
          <button id="new-csl-btn" class="btn btn-primary">+ Log CSL Project</button>
        </div>
        <div class="table-wrap">
          <table>
            <thead><tr><th>Learner</th><th>Strand</th><th>Project Title</th><th>Community Partner</th><th>Hours</th><th>Mentor</th><th>Status</th><th>Action</th></tr></thead>
            <tbody>
              ${logbooks.map((l) => `
                <tr>
                  <td><strong>${esc(l.full_name)}</strong> <span class="muted">(G${l.grade})</span></td>
                  <td><span class="badge badge-blue">${esc(l.strand)}</span></td>
                  <td><strong>${esc(l.project_title)}</strong><div class="muted">${esc(l.reflection_summary)}</div></td>
                  <td>${esc(l.community_partner)}</td>
                  <td>${l.hours_logged} hrs</td>
                  <td>${esc(l.mentor_name)} ${l.mentor_signed ? '✓' : ''}</td>
                  <td><span class="badge ${l.status === 'VERIFIED' || l.status === 'EXHIBITED' ? 'badge-emerald' : 'badge-gold'}">${esc(l.status)}</span></td>
                  <td>
                    ${l.status === 'SUBMITTED' ? `<button class="btn btn-sm btn-secondary verify-csl-btn" data-id="${l.id}">Verify</button>` : '—'}
                  </td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </div>
      </div>
    `;
    bindTabs();

    container.querySelector('#new-csl-btn').addEventListener('click', () => {
      openModal('Log Community Service Learning (CSL) Activity', `
        <form id="csl-form" class="form-stack">
          <div class="grid-3">
            <label><span>Learner</span><select name="student_id">${students.map((s) => `<option value="${s.id}">${esc(s.full_name)}</option>`).join('')}</select></label>
            <label><span>Grade</span><select name="grade"><option value="10">Grade 10</option><option value="11">Grade 11</option><option value="12">Grade 12</option></select></label>
            <label><span>Term</span><select name="term"><option value="1">Term 1</option><option value="2">Term 2</option><option value="3">Term 3</option></select></label>
          </div>
          <div class="grid-2">
            <label><span>CSL Strand</span><select name="strand"><option value="CITIZENSHIP">Citizenship</option><option value="LIFE_SKILLS">Life Skills</option><option value="ACTION_RESEARCH">Action Research</option><option value="SOCIAL_ENTREPRENEURSHIP">Social Entrepreneurship</option></select></label>
            <label><span>Hours Logged</span><input type="number" step="0.5" name="hours_logged" value="12" required /></label>
          </div>
          <label><span>Project Title</span><input name="project_title" required placeholder="e.g. Tree Nursery & School Climate Action" /></label>
          <div class="grid-2">
            <label><span>Community Partner</span><input name="community_partner" required placeholder="e.g. Kenya Forest Service Local Station" /></label>
            <label><span>Community Mentor</span><input name="mentor_name" required placeholder="Mentor Name" /></label>
          </div>
          <label><span>Learner Reflection Summary</span><textarea name="reflection_summary" rows="2"></textarea></label>
          <div class="modal-actions"><button type="submit" class="btn btn-primary">Save CSL Logbook</button></div>
        </form>
      `, (body, close) => {
        body.querySelector('#csl-form').addEventListener('submit', async (e) => {
          e.preventDefault();
          try {
            await api('/api/csl-logbooks', { method: 'POST', body: Object.fromEntries(new FormData(e.target).entries()) });
            toast('CSL logbook saved');
            close();
            await drawCsl();
          } catch (err) {
            toast(err.message, 'error');
          }
        });
      });
    });

    container.querySelectorAll('.verify-csl-btn').forEach((btn) => {
      btn.addEventListener('click', async () => {
        try {
          await api(`/api/csl-logbooks/${btn.dataset.id}`, { method: 'PATCH', body: { status: 'VERIFIED', mentor_signed: true } });
          toast('CSL portfolio verified');
          await drawCsl();
        } catch (err) {
          toast(err.message, 'error');
        }
      });
    });
  }

  async function drawMatrix() {
    const { profile, pathways } = await api('/api/school-profile');
    container.innerHTML = `
      ${tabsHtml()}
      <div class="grid-2">
        <div class="card">
          <h3 class="card-title">School Institutional Classification (MoE / KEMIS)</h3>
          <form id="school-cfg-form" class="form-stack" style="margin-top:12px">
            <label><span>School Name</span><input name="school_name" value="${esc(profile.school_name)}" /></label>
            <div class="grid-2">
              <label><span>KNEC Centre Code</span><input name="knec_centre_code" value="${esc(profile.knec_centre_code)}" /></label>
              <label><span>NEMIS Code</span><input name="nemis_code" value="${esc(profile.nemis_code)}" /></label>
            </div>
            <div class="grid-2">
              <label><span>Category</span><select name="school_category">
                ${['NATIONAL','EXTRA_COUNTY','COUNTY','SUB_COUNTY','PRIVATE'].map((c) => `<option value="${c}" ${profile.school_category === c ? 'selected' : ''}>${c}</option>`).join('')}
              </select></label>
              <label><span>Accommodation</span><select name="accommodation_type">
                ${['MIXED','BOARDING','DAY'].map((c) => `<option value="${c}" ${profile.accommodation_type === c ? 'selected' : ''}>${c}</option>`).join('')}
              </select></label>
            </div>
            <div>
              <div style="font-size:12.5px;font-weight:700;margin-bottom:6px">Enabled Pathways (${esc(profile.pathway_classification)} Pathway School)</div>
              <div style="display:flex;flex-direction:column;gap:6px">
                ${pathways.map((p) => `
                  <label class="check-chip"><input type="checkbox" name="pw" value="${p.id}" ${p.enabled ? 'checked' : ''} /> <span>${esc(p.name)}</span></label>
                `).join('')}
              </div>
            </div>
            <div class="modal-actions"><button type="submit" class="btn btn-primary">Save Institutional Profile</button></div>
          </form>
        </div>

        <div class="card">
          <h3 class="card-title">KNEC 8-Point Achievement Scale Reference</h3>
          <div class="table-wrap" style="margin-top:12px">
            <table>
              <thead><tr><th>Level</th><th>Score Band</th><th>Points (AL)</th><th>Description</th></tr></thead>
              <tbody>
                ${curriculum.knec_scale.map((b) => `
                  <tr>
                    <td>${knecBadge(b.level)}</td>
                    <td>${b.min}%+</td>
                    <td><strong>${b.points}</strong></td>
                    <td class="muted">${esc(b.label)}</td>
                  </tr>
                `).join('')}
              </tbody>
            </table>
          </div>
        </div>
      </div>

      <div class="card">
        <h3 class="card-title">Complete KICD Senior School Learning Areas Catalog (${curriculum.learning_areas.length})</h3>
        <div class="table-wrap" style="margin-top:12px">
          <table>
            <thead><tr><th>Code</th><th>Learning Area</th><th>Pathway / Core</th><th>Track</th><th>Lessons/Wk</th><th>Dual Cert</th></tr></thead>
            <tbody>
              ${curriculum.learning_areas.map((la) => `
                <tr>
                  <td><strong>${esc(la.code)}</strong></td>
                  <td>${esc(la.name)}</td>
                  <td>${la.is_compulsory ? '<span class="badge badge-emerald">COMPULSORY CORE</span>' : `<span class="badge badge-blue">${esc(la.pathway_code || 'SUPPORT')}</span>`}</td>
                  <td class="muted">${esc(la.track_name || la.core_group)}</td>
                  <td>${la.lessons_per_week}</td>
                  <td>${la.is_technical_vocational ? '<span class="badge badge-gold">Tech/Voc</span>' : '—'}</td>
                </tr>
              `).join('')}
            </tbody>
          </table>
        </div>
      </div>
    `;
    bindTabs();

    container.querySelector('#school-cfg-form').addEventListener('submit', async (e) => {
      e.preventDefault();
      const payload = Object.fromEntries(new FormData(e.target).entries());
      payload.enabled_pathway_ids = Array.from(container.querySelectorAll('input[name="pw"]:checked')).map((c) => Number(c.value));
      try {
        const res = await api('/api/school-profile', { method: 'PATCH', body: payload });
        toast(`Saved (${res.profile.pathway_classification} Pathway School)`);
        await drawMatrix();
      } catch (err) {
        toast(err.message, 'error');
      }
    });
  }

  await draw();
}
