import { api, esc, toast } from '../api.js';

export async function renderExtensions(container) {
  const { modules } = await api('/api/modules');
  const core = modules.filter((m) => m.category === 'CORE');
  const future = modules.filter((m) => m.category === 'FUTURE_EXTENSION');

  container.innerHTML = `
    <div class="alert alert-emerald" style="margin-bottom:18px">
      <strong>Modular Extension Architecture:</strong> Built with <code>app/core/module_registry.rb</code> and versioned SQLite migrations (<code>db/migrations/*.sql</code>). New Senior School features can be added independently as self-contained backend + UI modules.
    </div>

    <div class="card">
      <div class="card-header">
        <h3 class="card-title">Phase 2 & Future Extension Slots</h3>
        <span class="badge badge-blue">Toggleable by Principal / BOM Chair</span>
      </div>
      <div class="grid-2">
        ${future.map((m) => `
          <div class="card" style="margin:0;background:var(--surface-alt)">
            <div class="card-header">
              <div>
                <strong>${esc(m.title)}</strong>
                <div class="muted">Module key: <code>${esc(m.module_key)}</code> · v${esc(m.version)}</div>
              </div>
              <span class="badge ${m.enabled ? 'badge-emerald' : 'badge-neutral'}">${m.enabled ? 'ENABLED' : 'STAGED'}</span>
            </div>
            <p class="muted" style="margin-bottom:12px">${esc(m.description)}</p>
            <button class="btn btn-sm ${m.enabled ? 'btn-secondary' : 'btn-primary'} toggle-mod-btn" data-key="${esc(m.module_key)}" data-enabled="${m.enabled ? '1' : '0'}">
              ${m.enabled ? 'Disable Extension' : 'Enable Extension Slot'}
            </button>
          </div>
        `).join('')}
      </div>
    </div>

    <div class="card">
      <h3 class="card-title">Active Core Regulatory Modules (${core.length})</h3>
      <div class="table-wrap" style="margin-top:12px">
        <table>
          <thead><tr><th>Module Key</th><th>Title</th><th>Version</th><th>Status</th><th>Scope</th></tr></thead>
          <tbody>
            ${core.map((m) => `
              <tr>
                <td><code>${esc(m.module_key)}</code></td>
                <td><strong>${esc(m.title)}</strong></td>
                <td>v${esc(m.version)}</td>
                <td><span class="badge badge-emerald">ACTIVE CORE</span></td>
                <td class="muted">${esc(m.description)}</td>
              </tr>
            `).join('')}
          </tbody>
        </table>
      </div>
    </div>
  `;

  container.querySelectorAll('.toggle-mod-btn').forEach((btn) => {
    btn.addEventListener('click', async () => {
      const next = btn.dataset.enabled !== '1';
      try {
        await api(`/api/modules/${btn.dataset.key}`, { method: 'PATCH', body: { enabled: next } });
        toast(`${btn.dataset.key} ${next ? 'enabled' : 'disabled'}`);
        await renderExtensions(container);
      } catch (err) {
        toast(err.message, 'error');
      }
    });
  });
}
