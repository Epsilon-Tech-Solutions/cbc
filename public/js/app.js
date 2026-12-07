import { api, getToken, getCurrentUser, setSession, clearSession, toast, closeModal, esc } from './api.js';
import { renderDashboard } from './views/dashboard.js';
import { renderStudents } from './views/students.js';
import { renderAcademics } from './views/academics.js';
import { renderStaff } from './views/staff.js';
import { renderTenders } from './views/tenders.js';
import { renderExtensions } from './views/extensions.js';

const VIEW_MAP = {
  dashboard: { title: 'Executive Overview', render: renderDashboard },
  students: { title: 'Students, Placement & Capitation', render: renderStudents },
  academics: { title: 'Academics, KICD & KNEC CBA', render: renderAcademics },
  staff: { title: 'Staff, TSC/TPAD & BOM', render: renderStaff },
  tenders: { title: 'Tenders & PPADA Compliance', render: renderTenders },
  extensions: { title: 'Extensions & Future Modules', render: renderExtensions }
};

let activeRoute = 'dashboard';
let modulesCache = [];

function showAuthModal(show = true) {
  const modal = document.getElementById('auth-modal');
  if (show) modal.classList.remove('hidden');
  else modal.classList.add('hidden');
}

async function populateDemoRoles() {
  try {
    const { accounts } = await api('/api/auth/demo-accounts');
    const select = document.getElementById('demo-role-select');
    select.innerHTML = '<option value="">-- Choose a demo role --</option>' +
      accounts.map((a) => `<option value="${esc(a.username)}">${esc(a.role)} — ${esc(a.full_name)} (${esc(a.username)})</option>`).join('');
  } catch {
    // ignore if offline
  }
}

function updateUserHeader(user) {
  const pill = document.getElementById('user-pill');
  const loginBtn = document.getElementById('login-open-btn');
  if (user) {
    document.getElementById('user-name').textContent = user.full_name;
    document.getElementById('user-role').textContent = user.role;
    pill.classList.remove('hidden');
    loginBtn.classList.add('hidden');
  } else {
    pill.classList.add('hidden');
    loginBtn.classList.remove('hidden');
  }
}

async function renderSidebar() {
  try {
    const { modules } = await api('/api/modules');
    modulesCache = modules;
  } catch {
    modulesCache = [
      { module_key: 'dashboard', title: 'Executive Overview', category: 'CORE', enabled: 1 },
      { module_key: 'students', title: 'Students & Capitation', category: 'CORE', enabled: 1 },
      { module_key: 'academics', title: 'Academics & KNEC CBA', category: 'CORE', enabled: 1 },
      { module_key: 'staff', title: 'Staff, TSC/TPAD & BOM', category: 'CORE', enabled: 1 },
      { module_key: 'tenders', title: 'Tenders & PPADA', category: 'CORE', enabled: 1 }
    ];
  }

  const nav = document.getElementById('sidebar-nav');
  const core = modulesCache.filter((m) => m.category === 'CORE');
  const enabledExt = modulesCache.filter((m) => m.category === 'FUTURE_EXTENSION' && m.enabled === 1);

  let html = '<div class="nav-section-label">Core Senior School</div>';
  core.forEach((m) => {
    html += `<button class="nav-item ${activeRoute === m.module_key ? 'active' : ''}" data-route="${esc(m.module_key)}">${esc(m.title)}</button>`;
  });

  html += '<div class="nav-section-label">Extensibility</div>';
  html += `<button class="nav-item ${activeRoute === 'extensions' ? 'active' : ''}" data-route="extensions">Future Modules Hub</button>`;
  enabledExt.forEach((m) => {
    html += `<button class="nav-item ${activeRoute === m.module_key ? 'active' : ''}" data-route="extensions"><span>${esc(m.title)}</span><span class="badge badge-gold">BETA</span></button>`;
  });

  nav.innerHTML = html;
  nav.querySelectorAll('.nav-item').forEach((btn) => {
    btn.addEventListener('click', () => navigate(btn.dataset.route));
  });
}

export async function navigate(route) {
  activeRoute = VIEW_MAP[route] ? route : 'dashboard';
  const view = VIEW_MAP[activeRoute];
  document.getElementById('page-title').textContent = view.title;
  await renderSidebar();
  const container = document.getElementById('view-container');
  container.innerHTML = '<div class="card"><p class="muted">Loading module...</p></div>';
  try {
    await view.render(container, { navigate });
  } catch (err) {
    container.innerHTML = `<div class="alert alert-danger">${esc(err.message)}</div>`;
  }
}

async function bootstrapSession() {
  await populateDemoRoles();
  const token = getToken();
  if (!token) {
    updateUserHeader(null);
    showAuthModal(true);
    return;
  }
  try {
    const { user } = await api('/api/auth/me');
    setSession(token, user);
    updateUserHeader(user);
    const { profile } = await api('/api/school-profile');
    document.getElementById('school-badge').textContent =
      `${profile.school_name} · ${profile.pathway_classification} PATHWAY · Term ${profile.current_term} ${profile.current_academic_year}`;
    await navigate(activeRoute);
  } catch {
    clearSession();
    updateUserHeader(null);
    showAuthModal(true);
  }
}

document.addEventListener('DOMContentLoaded', () => {
  document.getElementById('detail-modal-close').addEventListener('click', closeModal);
  document.getElementById('switch-user-btn').addEventListener('click', () => showAuthModal(true));
  document.getElementById('login-open-btn').addEventListener('click', () => showAuthModal(true));

  document.getElementById('demo-role-select').addEventListener('change', (e) => {
    if (e.target.value) {
      document.getElementById('login-username').value = e.target.value;
      document.getElementById('login-password').value = 'cbc2026!';
    }
  });

  document.getElementById('login-form').addEventListener('submit', async (e) => {
    e.preventDefault();
    const errBox = document.getElementById('login-error');
    errBox.classList.add('hidden');
    try {
      const username = document.getElementById('login-username').value.trim();
      const password = document.getElementById('login-password').value;
      const res = await api('/api/auth/login', {
        method: 'POST',
        body: { username, password }
      });
      setSession(res.token, res.user);
      updateUserHeader(res.user);
      showAuthModal(false);
      toast(`Signed in as ${res.user.full_name} (${res.user.role})`);
      await bootstrapSession();
    } catch (err) {
      errBox.textContent = err.message;
      errBox.classList.remove('hidden');
    }
  });

  window.addEventListener('cbc:unauthorized', () => {
    clearSession();
    updateUserHeader(null);
    showAuthModal(true);
  });

  bootstrapSession();
});
