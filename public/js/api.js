const TOKEN_KEY = 'cbc_auth_token';
const USER_KEY = 'cbc_auth_user';

export function getToken() {
  return localStorage.getItem(TOKEN_KEY) || '';
}

export function getCurrentUser() {
  try {
    const raw = localStorage.getItem(USER_KEY);
    return raw ? JSON.parse(raw) : null;
  } catch {
    return null;
  }
}

export function setSession(token, user) {
  localStorage.setItem(TOKEN_KEY, token);
  localStorage.setItem(USER_KEY, JSON.stringify(user));
}

export function clearSession() {
  localStorage.removeItem(TOKEN_KEY);
  localStorage.removeItem(USER_KEY);
}

export function toast(message, type = 'success') {
  const container = document.getElementById('toast-container');
  const el = document.createElement('div');
  el.className = `toast ${type}`;
  el.textContent = message;
  container.appendChild(el);
  setTimeout(() => el.remove(), 3800);
}

export async function api(path, options = {}) {
  const token = getToken();
  const headers = {
    'Content-Type': 'application/json',
    ...(options.headers || {})
  };
  if (token) headers['Authorization'] = `Bearer ${token}`;

  const res = await fetch(path, {
    method: options.method || 'GET',
    headers,
    body: options.body ? JSON.stringify(options.body) : undefined
  });

  if (options.rawText) {
    if (!res.ok) {
      const errJson = await res.json().catch(() => ({ error: res.statusText }));
      throw new Error(errJson.error || res.statusText);
    }
    return await res.text();
  }

  const data = await res.json().catch(() => ({}));
  if (!res.ok) {
    if (res.status === 401) {
      window.dispatchEvent(new CustomEvent('cbc:unauthorized'));
    }
    throw new Error(data.error || `Request failed (${res.status})`);
  }
  return data;
}

export function ksh(amount) {
  return `KSh ${Number(amount || 0).toLocaleString('en-KE', { minimumFractionDigits: 0, maximumFractionDigits: 0 })}`;
}

export function esc(str) {
  return String(str ?? '')
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;');
}

export function knecBadge(level) {
  if (!level) return '<span class="badge badge-neutral">—</span>';
  if (level.startsWith('EE')) return `<span class="badge badge-emerald">${esc(level)}</span>`;
  if (level.startsWith('ME')) return `<span class="badge badge-blue">${esc(level)}</span>`;
  if (level.startsWith('AE')) return `<span class="badge badge-gold">${esc(level)}</span>`;
  return `<span class="badge badge-danger">${esc(level)}</span>`;
}

export function openModal(title, htmlContent, onBind) {
  const modal = document.getElementById('detail-modal');
  document.getElementById('detail-modal-title').textContent = title;
  const body = document.getElementById('detail-modal-body');
  body.innerHTML = htmlContent;
  modal.classList.remove('hidden');
  if (onBind) onBind(body, () => modal.classList.add('hidden'));
}

export function closeModal() {
  document.getElementById('detail-modal').classList.add('hidden');
}
