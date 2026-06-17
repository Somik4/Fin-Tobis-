// ═══════════════════════════════════════════════════════════════════════════
// FIN TOBIS — Admin Command Center · Web Panel Logic
// Firebase Realtime Database integration + simulation engine
// ═══════════════════════════════════════════════════════════════════════════

import { initializeApp } from 'https://www.gstatic.com/firebasejs/10.12.2/firebase-app.js';
import {
  getDatabase,
  ref,
  onValue,
  remove,
  get,
  set,
  serverTimestamp
} from 'https://www.gstatic.com/firebasejs/10.12.2/firebase-database.js';
import {
  getAuth,
  signInAnonymously,
  signOut,
  onAuthStateChanged
} from 'https://www.gstatic.com/firebasejs/10.12.2/firebase-auth.js';

// ─── Config (credentials loaded from config.js — hashed) ─────────────────────
import { firebaseConfig, ADMIN_USER_HASH, ADMIN_PASSWORD_HASH } from './config.js';

// SHA-256 hash helper for secure credential comparison
async function sha256(str) {
  const buf = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(str));
  return [...new Uint8Array(buf)].map(x => x.toString(16).padStart(2, '0')).join('');
}

const app  = initializeApp(firebaseConfig);
const db   = getDatabase(app);
const auth = getAuth(app);
window._fbAuth = { getAuth, signOut };

// Sign in anonymously — same as Flutter app — needed to pass Firebase rules
let authReady = false;
signInAnonymously(auth)
  .then(() => {
    authReady = true;
  })
  .catch(err => {
    console.error('[Auth] Anonymous sign-in failed:', err.message);
  });

onAuthStateChanged(auth, user => {
  const dot   = document.getElementById('sidebar-status-dot');
  const label = document.getElementById('sidebar-status-label');
  if (user) {
    authReady = true;
    if (dot)   dot.style.background   = '#10B981';
    if (label) label.textContent = 'Firebase Ready';
  } else {
    authReady = false;
    if (dot)   dot.style.background   = '#EF4444';
    if (label) label.textContent = 'Auth Pending…';
  }
});

// ─── Bus Routes Data (loaded from Firebase, hardcoded fallback) ──────────────
let BUS_ROUTES = {
  'Ligne 3': {
    from: 'Wilaya - Vallée des Oiseaux',
    to:   'El Houda Terminus',
    stops: [
      { id:1,  name:'Wilaya - Vallée des Oiseaux', lat:30.4196, lng:-9.6022 },
      { id:2,  name:'Talborjt Artisanat',           lat:30.4237, lng:-9.5906 },
      { id:3,  name:'Ennahda Mosquée',              lat:30.4218, lng:-9.5852 },
      { id:4,  name:"L'Wafa - L'Qods",             lat:30.4192, lng:-9.5808 },
      { id:5,  name:'Place Hay Assalam',            lat:30.4170, lng:-9.5770 },
      { id:6,  name:'Entrée Hay Assalam',           lat:30.4152, lng:-9.5735 },
      { id:7,  name:'Les Amicales',                 lat:30.4138, lng:-9.5696 },
      { id:8,  name:'Les Amicales Mosquée',         lat:30.4120, lng:-9.5660 },
      { id:9,  name:'Av. 29 Février - Centre',      lat:30.4105, lng:-9.5618 },
      { id:10, name:'La Poste Principale',          lat:30.4088, lng:-9.5580 },
      { id:11, name:'11 Janvier - Dakhla',          lat:30.4108, lng:-9.5495 },
      { id:12, name:'Dakhla Mosquée Abou Baker',    lat:30.4095, lng:-9.5445 },
      { id:13, name:"Dakhla L'Fath",                lat:30.4078, lng:-9.5398 },
      { id:14, name:'Lagouira',                     lat:30.4060, lng:-9.5352 },
      { id:15, name:'Lagouira 2',                   lat:30.4042, lng:-9.5310 },
      { id:16, name:'Lagouira Najah',               lat:30.4025, lng:-9.5268 },
      { id:17, name:'Anouar Souss',                 lat:30.4010, lng:-9.5228 },
      { id:18, name:'Marin Pêcheur',                lat:30.3998, lng:-9.5188 },
      { id:19, name:'Mansour Eddahbi - Nakhli',     lat:30.3985, lng:-9.5148 },
      { id:20, name:'Iman Boukhari - Tafoukt',      lat:30.3972, lng:-9.5108 },
      { id:21, name:'Iman Boukhari - ERAC',         lat:30.3958, lng:-9.5070 },
      { id:22, name:'Lagouira Farha',               lat:30.3945, lng:-9.5035 },
      { id:23, name:'Complexe Jamal Dorra',         lat:30.3932, lng:-9.4998 },
      { id:24, name:'ERAC 20 Août',                 lat:30.3918, lng:-9.4960 },
      { id:25, name:'El Houda Banques',             lat:30.3905, lng:-9.4920 },
      { id:26, name:'Houda Annexe Omrane',          lat:30.3995, lng:-9.5380 },
      { id:27, name:'El Houda Terminus',            lat:30.3992, lng:-9.5375 },
    ]
  },
  'Ligne 20': {
    from: 'Place Inezgane',
    to:   'Complexe Commercial Ain Kolea',
    stops: [
      { id:1,  name:'Place Inezgane',               lat:30.3553, lng:-9.5363 },
      { id:2,  name:'Inezgane Gare Routière',       lat:30.3575, lng:-9.5398 },
      { id:3,  name:'Hay Nahda Inezgane',           lat:30.3610, lng:-9.5432 },
      { id:4,  name:'Hay Salam Inezgane',           lat:30.3580, lng:-9.5480 },
      { id:5,  name:'Route Biougra',                lat:30.3545, lng:-9.5530 },
      { id:6,  name:'Aït Melloul Centre',           lat:30.3340, lng:-9.4997 },
      { id:7,  name:'Aït Melloul Mosquée',          lat:30.3322, lng:-9.4960 },
      { id:8,  name:'Hay Mohammadi Aït Melloul',    lat:30.3305, lng:-9.4918 },
      { id:9,  name:'Rond-Point Aït Melloul',       lat:30.3288, lng:-9.4880 },
      { id:10, name:'Zone Industrielle Aït Melloul',lat:30.3270, lng:-9.4842 },
      { id:11, name:'Quartier Al Massira',          lat:30.3252, lng:-9.4800 },
      { id:12, name:'Hay Ennahda Aït Melloul',      lat:30.3235, lng:-9.4758 },
      { id:13, name:'Souk Tlata Aït Melloul',       lat:30.3218, lng:-9.4715 },
      { id:14, name:'Ain Kolea Entrée',             lat:30.3200, lng:-9.4672 },
      { id:15, name:'Complexe Commercial Ain Kolea',lat:30.3185, lng:-9.4630 },
    ]
  },
  'Ligne 16': {
    from: 'Vallée des Oiseaux',
    to:   'Adrar',
    stops: [
      { id:1,  name:'Vallée des Oiseaux',           lat:30.4206, lng:-9.5962 },
      { id:2,  name:'Talborjt Artisanat',           lat:30.4179, lng:-9.5928 },
      { id:3,  name:'Talborjt Marché',              lat:30.4161, lng:-9.5904 },
      { id:4,  name:'Avenue Hassan II',             lat:30.4152, lng:-9.5891 },
      { id:5,  name:'Souk El Had',                  lat:30.4065, lng:-9.5856 },
      { id:6,  name:"Dakhla L'Fath",                lat:30.3982, lng:-9.5698 },
      { id:7,  name:'Aswak Assalam Dakhla',         lat:30.3925, lng:-9.5604 },
      { id:8,  name:'Tilila Centre',                lat:30.4047, lng:-9.5538 },
      { id:9,  name:"Tilila L'Khawarizmi",          lat:30.4096, lng:-9.5496 },
      { id:10, name:'Universiapolis',               lat:30.4443, lng:-9.5757 },
      { id:11, name:'Faculté des Lettres',          lat:30.4467, lng:-9.5750 },
      { id:12, name:'Faculté des Sciences',         lat:30.4485, lng:-9.5729 },
      { id:13, name:'Cité Universitaire',           lat:30.4437, lng:-9.5795 },
      { id:14, name:'Adrar Entrée',                 lat:30.4595, lng:-9.5640 },
      { id:15, name:'Adrar Centre',                 lat:30.4615, lng:-9.5626 },
      { id:16, name:'Adrar Terminus',               lat:30.4632, lng:-9.5615 },
    ]
  },
  'Ligne 97': {
    from: 'Inezgane Souk',
    to:   'Vallée des Oiseaux',
    stops: [
      { id:1,  name:'Inezgane Souk',                lat:30.3553, lng:-9.5363 },
      { id:2,  name:'Inezgane Gare Routière',       lat:30.3575, lng:-9.5398 },
      { id:3,  name:'Hay Nahda Inezgane',           lat:30.3610, lng:-9.5432 },
      { id:4,  name:'Route Nationale',              lat:30.3650, lng:-9.5468 },
      { id:5,  name:'Aït Melloul Entrée',           lat:30.3695, lng:-9.5510 },
      { id:6,  name:'Cité El Wifaq',                lat:30.3738, lng:-9.5555 },
      { id:7,  name:'Rond-Point Biougra',           lat:30.3780, lng:-9.5598 },
      { id:8,  name:'Tassila',                      lat:30.3822, lng:-9.5640 },
      { id:9,  name:'Hay Azrou',                    lat:30.3865, lng:-9.5682 },
      { id:10, name:'Complexe Al Amal',             lat:30.3908, lng:-9.5722 },
      { id:11, name:'Avenue des FAR',               lat:30.3950, lng:-9.5762 },
      { id:12, name:'Boulevard Zerktouni',          lat:30.3992, lng:-9.5800 },
      { id:13, name:'Nouveau Talborjt',             lat:30.4032, lng:-9.5838 },
      { id:14, name:'Mosquée Hassan II',            lat:30.4068, lng:-9.5870 },
      { id:15, name:'Centre Ville Agadir',          lat:30.4102, lng:-9.5900 },
      { id:16, name:'La Poste Agadir',              lat:30.4135, lng:-9.5930 },
      { id:17, name:'Place Salam',                  lat:30.4165, lng:-9.5960 },
      { id:18, name:'Vallée des Oiseaux',           lat:30.4196, lng:-9.6022 },
    ]
  },
  'Ligne 33': {
    from: 'Mouquaouama',
    to:   'Tamri Centre',
    stops: [
      { id:1,  name:'Mouquaouama',                  lat:30.4130, lng:-9.5800 },
      { id:2,  name:'Quartier Industriel',          lat:30.4200, lng:-9.5870 },
      { id:3,  name:'Anza Plage',                   lat:30.4340, lng:-9.5910 },
      { id:4,  name:'Cap Ghir Route',               lat:30.4520, lng:-9.6050 },
      { id:5,  name:'Aourir',                       lat:30.4910, lng:-9.6560 },
      { id:6,  name:'Taghazout Entrée',             lat:30.5410, lng:-9.7100 },
      { id:7,  name:'Taghazout Centre',             lat:30.5445, lng:-9.7138 },
      { id:8,  name:'Imourane',                     lat:30.5650, lng:-9.7340 },
      { id:9,  name:'Km 17',                        lat:30.5920, lng:-9.7560 },
      { id:10, name:'Pointe Ancre',                 lat:30.6220, lng:-9.7810 },
      { id:11, name:'Tamri Entrée',                 lat:30.6620, lng:-9.8060 },
      { id:12, name:'Tamri Centre',                 lat:30.6960, lng:-9.8297 },
    ]
  },
  'Ligne 34': {
    from: 'Wilaya',
    to:   'Bensergao',
    stops: [
      { id:1,  name:'Wilaya',                       lat:30.4225, lng:-9.5950 },
      { id:2,  name:'Avenue Mohammed V',            lat:30.4210, lng:-9.5918 },
      { id:3,  name:'Place Salam',                  lat:30.4188, lng:-9.5888 },
      { id:4,  name:'Hay Dakhla',                   lat:30.4160, lng:-9.5855 },
      { id:5,  name:'Rond-Point Qualité',           lat:30.4132, lng:-9.5828 },
      { id:6,  name:'Cité Suisse',                  lat:30.4102, lng:-9.5805 },
      { id:7,  name:'Hay Salam',                    lat:30.4070, lng:-9.5788 },
      { id:8,  name:'Avenue Moktar Soussi',         lat:30.4038, lng:-9.5775 },
      { id:9,  name:'Complexe Jamal Dorra',         lat:30.4005, lng:-9.5762 },
      { id:10, name:'Hay El Mohammadi',             lat:30.3972, lng:-9.5752 },
      { id:11, name:'Bensergao Centre',             lat:30.3938, lng:-9.5745 },
      { id:12, name:'Bensergao',                    lat:30.3900, lng:-9.5738 },
    ]
  },
};

// ─── Global State ────────────────────────────────────────────────────────────
let simRunning     = false;
let simIntervals   = {};
let simStartTime   = null;
let simUptimeTimer = null;
let cachedSessions = [];
const activityLogs = [
  { color:'#10B981', title:'System Initialized', sub:'Admin • Just now', ts: Date.now() }
];

// ─── Login Logic ──────────────────────────────────────────────────────────────
let loginAttempts = 0;
let lockoutUntil = 0;

window.handleLogin = async function(e) {
  e.preventDefault();
  const userInput = document.getElementById('login-user').value.trim();
  const passInput = document.getElementById('login-pass').value;
  const btn       = document.getElementById('login-submit-btn');
  const label     = document.getElementById('login-btn-label');
  const spinner   = document.getElementById('login-spinner');
  const errorBox  = document.getElementById('login-error');
  const errMsg    = document.getElementById('login-error-msg');

  // Brute-force lockout check
  if (Date.now() < lockoutUntil) {
    const secs = Math.ceil((lockoutUntil - Date.now()) / 1000);
    errMsg.textContent = `Too many attempts. Try again in ${secs}s`;
    errorBox.classList.remove('hidden');
    return;
  }

  // Show loading state
  btn.disabled = true;
  label.classList.add('hidden');
  spinner.classList.remove('hidden');
  errorBox.classList.add('hidden');

  // Hash inputs and compare against stored hashes
  const [userHash, passHash] = await Promise.all([sha256(userInput), sha256(passInput)]);

  // Small delay for UX feel
  setTimeout(() => {
    if (userHash === ADMIN_USER_HASH && passHash === ADMIN_PASSWORD_HASH) {
      // ✅ Success — reset attempts, fade to dashboard
      loginAttempts = 0;
      const screen = document.getElementById('passcode-screen');
      screen.style.transition = 'opacity 0.4s ease';
      screen.style.opacity = '0';
      setTimeout(() => {
        screen.classList.add('hidden');
        const dash = document.getElementById('dashboard');
        dash.classList.remove('hidden');
        dash.style.opacity = '0';
        dash.style.transition = 'opacity 0.4s ease';
        requestAnimationFrame(() => { dash.style.opacity = '1'; });
        initDashboard();
      }, 400);
    } else {
      // ❌ Wrong credentials — increment attempts
      loginAttempts++;
      if (loginAttempts >= 5) {
        lockoutUntil = Date.now() + 30000; // 30s lockout
        loginAttempts = 0;
      }

      btn.disabled = false;
      label.classList.remove('hidden');
      spinner.classList.add('hidden');

      // Show error banner
      if (!userInput || !passInput) {
        errMsg.textContent = 'Please enter both username and password';
      } else {
        errMsg.textContent = `Incorrect credentials (${5 - loginAttempts} attempts remaining)`;
      }
      errorBox.classList.remove('hidden');

      // Shake the form
      const card = document.querySelector('.login-card');
      card.classList.add('shake');
      setTimeout(() => card.classList.remove('shake'), 500);

      // Highlight inputs in error state
      document.getElementById('login-user').classList.add('input-error');
      document.getElementById('login-pass').classList.add('input-error');
      document.getElementById('login-pass').value = '';

      setTimeout(() => {
        document.getElementById('login-user').classList.remove('input-error');
        document.getElementById('login-pass').classList.remove('input-error');
      }, 2000);
    }
  }, 600);
};

window.togglePasswordVisibility = function() {
  const passInput = document.getElementById('login-pass');
  const eyeIcon   = document.getElementById('eye-icon');
  const isHidden  = passInput.type === 'password';
  passInput.type  = isHidden ? 'text' : 'password';
  eyeIcon.innerHTML = isHidden
    ? `<path d="M17.94 17.94A10.07 10.07 0 0 1 12 20c-7 0-11-8-11-8a18.45 18.45 0 0 1 5.06-5.94M9.9 4.24A9.12 9.12 0 0 1 12 4c7 0 11 8 11 8a18.5 18.5 0 0 1-2.16 3.19m-6.72-1.07a3 3 0 1 1-4.24-4.24"/><line x1="1" y1="1" x2="23" y2="23"/>`
    : `<path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/>`;
};

// ─── Dashboard Init ──────────────────────────────────────────────────────────
async function initDashboard() {
  await loadRoutesFromFirebase();
  console.log('[Init] BUS_ROUTES:', Object.keys(BUS_ROUTES));

  // Wait for auth to be ready (needed for Firebase writes/deletes)
  let authWait = 0;
  while (!authReady && authWait < 5000) {
    await new Promise(r => setTimeout(r, 200));
    authWait += 200;
  }
  console.log('[Init] authReady:', authReady, 'waited:', authWait + 'ms');

  await cleanStaleBuses();
  buildRoutesSection();
  buildSimRoutesGrid();
  buildTopologyGrid();
  renderRouteManager();
  renderLogs();
  connectFirebase();
  loadCurrentAlert();
  addLog('#10B981', 'Admin panel loaded', 'Web • ' + timeNow());
}

// Clean up bus data for routes that no longer exist
async function cleanStaleBuses() {
  try {
    const snapshot = await get(ref(db, 'buses'));
    if (!snapshot.exists()) { console.log('[Cleanup] No buses in Firebase'); return; }
    const busesData = snapshot.val();
    const allBusLines = Object.keys(busesData);
    const routeLines = Object.keys(BUS_ROUTES);
    console.log('[Cleanup] Bus lines in Firebase:', allBusLines);
    console.log('[Cleanup] Route lines in BUS_ROUTES:', routeLines);
    let cleaned = 0;
    for (const lineName of allBusLines) {
      if (!BUS_ROUTES[lineName]) {
        console.log(`[Cleanup] Removing stale: ${lineName}`);
        // Remove each bus entry individually (Firebase rules allow writes at bus-level, not line-level)
        const lineData = busesData[lineName];
        if (lineData && typeof lineData === 'object') {
          for (const busId of Object.keys(lineData)) {
            await remove(ref(db, `buses/${lineName}/${busId}`)).catch(err => {
              console.warn(`[Cleanup] Could not remove buses/${lineName}/${busId}:`, err.message);
            });
          }
        }
        cleaned++;
      }
    }
    if (cleaned > 0) {
      addLog('#F59E0B', `Cleaned ${cleaned} stale bus entries from Firebase`, 'System • ' + timeNow());
      showToast(`Cleaned ${cleaned} stale routes from Firebase`, 'info');
    }
  } catch (err) {
    console.error('[Cleanup] Failed:', err);
  }
}

// ─── Firebase Connection ──────────────────────────────────────────────────────
function connectFirebase() {
  const busesRef = ref(db, 'buses');

  // Connection check via .info/connected
  const connRef = ref(db, '.info/connected');
  onValue(connRef, (snap) => {
    const connected = snap.val() === true;
    const fbVal = document.getElementById('fb-connection-val');
    if (fbVal) {
      fbVal.textContent = connected ? 'Connected ✓' : 'Disconnected';
      fbVal.className = 'fb-stat-val ' + (connected ? 'fb-connected' : 'fb-disconnected');
    }
    if (connected) {
      addLog('#10B981', 'Firebase RTDB connected', 'System • ' + timeNow());
      // Ping latency on connect
      pingLatency();
    }
  });

  // Live sessions listener
  onValue(busesRef, (snap) => {
    const sessions = [];
    const raw = snap.val();
    if (raw) {
      Object.entries(raw).forEach(([line, lineVal]) => {
        if (typeof lineVal === 'object') {
          Object.entries(lineVal).forEach(([busKey, busVal]) => {
            if (typeof busVal === 'object') {
              sessions.push({ id: busKey, line, ...busVal });
            }
          });
        }
      });
    }
    cachedSessions = sessions;
    updateSessionUI(sessions);
    updateStatsUI(sessions);
    updateTopologyGrid(sessions);
  });
}

function updateSessionUI(sessions) {
  const fbList  = document.getElementById('firebase-sessions-list');
  const ovList  = document.getElementById('overview-sessions-list');
  const statSes = document.getElementById('stat-sessions-val');

  if (statSes) statSes.textContent = sessions.length;

  if (sessions.length === 0) {
    const empty = '<div class="session-empty">No active sessions in database.</div>';
    if (fbList)  fbList.innerHTML  = empty;
    if (ovList)  ovList.innerHTML  = empty;
    return;
  }

  // Firebase section — full list
  if (fbList) {
    fbList.innerHTML = sessions.map(s => {
      const isSim    = s.is_simulated === true;
      const isActive = s.is_active === true;
      const dotCls   = isActive ? (isSim ? 'sim' : 'live') : 'offline';
      const label    = isActive ? (isSim ? 'SIM' : 'LIVE') : 'OFF';
      const badgeCol = isActive ? (isSim ? 'rgba(6,182,212,.15)' : 'rgba(16,185,129,.15)') : 'rgba(255,255,255,.06)';
      const textCol  = isActive ? (isSim ? '#06B6D4' : '#10B981') : '#475569';
      const displayId = s.id.length > 10 ? s.id.substring(0, 10) + '…' : s.id;
      return `
        <div class="session-row">
          <div class="session-dot ${dotCls}"></div>
          <div class="session-label">${s.line} · ${displayId}</div>
          <div class="session-sub">${s.lat ? `${parseFloat(s.lat).toFixed(4)}, ${parseFloat(s.lng).toFixed(4)}` : '—'}</div>
          <div class="session-badge" style="background:${badgeCol};color:${textCol}">${label}</div>
        </div>`;
    }).join('');
  }

  // Overview — mini list (max 4)
  if (ovList) {
    const slice = sessions.slice(0, 4);
    let html = slice.map(s => {
      const isSim    = s.is_simulated === true;
      const isActive = s.is_active === true;
      const dotCol   = isActive ? (isSim ? '#06B6D4' : '#10B981') : '#475569';
      const label    = isActive ? (isSim ? 'SIM' : 'LIVE') : 'OFF';
      const badgeCol = isActive ? (isSim ? 'rgba(6,182,212,.15)' : 'rgba(16,185,129,.15)') : 'rgba(255,255,255,.06)';
      const textCol  = isActive ? (isSim ? '#06B6D4' : '#10B981') : '#475569';
      return `
        <div class="mini-session-row">
          <div class="mini-session-dot" style="background:${dotCol}"></div>
          <div class="mini-session-label">${s.line} · ${s.id.substring(0,8)}</div>
          <div class="mini-session-badge" style="background:${badgeCol};color:${textCol};border-radius:3px;padding:2px 5px;font-size:0.6rem;font-weight:900">${label}</div>
        </div>`;
    }).join('');
    if (sessions.length > 4) {
      html += `<div class="session-empty">+${sessions.length - 4} more sessions…</div>`;
    }
    ovList.innerHTML = html;
  }
}

function updateStatsUI(sessions) {
  const activeBuses = sessions.filter(s => s.is_active === true).length;
  const statBuses = document.getElementById('stat-buses-val');
  if (statBuses) statBuses.textContent = activeBuses;

  const topoCount = document.getElementById('topo-active-count');
  if (topoCount) topoCount.textContent = activeBuses;
}

// ─── Topology Grid ────────────────────────────────────────────────────────────
function buildTopologyGrid() {
  const grid = document.getElementById('topology-grid');
  if (!grid) return;
  grid.innerHTML = Object.entries(BUS_ROUTES).map(([name, route]) => `
    <div class="topo-node offline" id="topo-${sanitizeId(name)}">
      <div class="topo-node-header">
        <div class="topo-node-name">${name}</div>
        <div class="topo-node-badge badge-off" id="topo-badge-${sanitizeId(name)}">OFF</div>
      </div>
      <div class="topo-node-route">${route.from} → ${route.to}</div>
    </div>
  `).join('');
}

function updateTopologyGrid(sessions) {
  const lineMap = {};
  sessions.forEach(s => {
    if (!lineMap[s.line]) lineMap[s.line] = { live: 0, sim: 0 };
    if (s.is_active) {
      if (s.is_simulated) lineMap[s.line].sim++;
      else lineMap[s.line].live++;
    }
  });

  Object.keys(BUS_ROUTES).forEach(name => {
    const node  = document.getElementById(`topo-${sanitizeId(name)}`);
    const badge = document.getElementById(`topo-badge-${sanitizeId(name)}`);
    if (!node || !badge) return;
    node.className = 'topo-node';
    badge.className = 'topo-node-badge';

    const info = lineMap[name];
    if (info) {
      if (info.live > 0) {
        node.classList.add('live');
        badge.classList.add('badge-live');
        badge.textContent = 'LIVE';
      } else if (info.sim > 0) {
        node.classList.add('sim');
        badge.classList.add('badge-sim');
        badge.textContent = 'SIM';
      } else {
        node.classList.add('offline');
        badge.classList.add('badge-off');
        badge.textContent = 'OFF';
      }
    } else {
      node.classList.add('offline');
      badge.classList.add('badge-off');
      badge.textContent = 'OFF';
    }
  });
}

// ─── Simulation ───────────────────────────────────────────────────────────────
window.toggleSimulation = function() {
  if (simRunning) stopSimulation();
  else startSimulation();
};

function startSimulation() {
  // Guard: wait for anonymous auth before writing to Firebase
  if (!authReady) {
    showToast('Firebase auth not ready yet — please wait a moment and try again', 'warning');
    addLog('#F59E0B', 'Sim blocked — Firebase auth pending', 'System • ' + timeNow());
    return;
  }

  simRunning    = true;
  simStartTime  = Date.now();
  addLog('#38BDF8', `Simulation Started (${Object.keys(BUS_ROUTES).length} lines)`, 'System • ' + timeNow());
  showToast('Simulation started — ' + Object.keys(BUS_ROUTES).length + ' lines active', 'success');
  updateSimUI();

  let firstWriteFailed = false;

  // Write initial bus positions and start moving them
  Object.entries(BUS_ROUTES).forEach(([line, route]) => {
    const busId  = `demo_bus_${line.replace(/\s+/g,'_').toLowerCase()}`;
    let stopIdx  = 0;
    let forward  = true;

    const stop   = route.stops[stopIdx];
    const busRef = ref(db, `buses/${line}/${busId}`);

    // Write initial entry — show real error if it fails
    set(busRef, {
      latitude:          stop.lat,
      longitude:         stop.lng,
      timestamp:         serverTimestamp(),
      last_updated:      new Date().toISOString(),
      is_active:         true,
      is_simulated:      true,
      destination:       route.to,
      nearest_stop_name: stop.name,
      nearest_stop_id:   stop.id,
    }).then(() => {
      console.log(`[Sim] ✓ Written: ${line} → ${stop.name}`);
    }).catch(err => {
      console.error(`[Sim] ✗ Failed: ${line}`, err.message);
      if (!firstWriteFailed) {
        firstWriteFailed = true;
        const isPermission = err.message.includes('PERMISSION_DENIED') || err.message.includes('permission');
        const msg = isPermission
          ? 'Firebase write blocked — check database security rules allow anonymous writes to buses/'
          : `Firebase write error: ${err.message}`;
        addLog('#EF4444', msg, 'System • ' + timeNow());
        showToast(msg, 'error');
        stopSimulation();
      }
    });

    // Move bus every 4s
    simIntervals[line] = setInterval(() => {
      if (!simRunning) return;
      if (forward) {
        stopIdx++;
        if (stopIdx >= route.stops.length - 1) forward = false;
      } else {
        stopIdx--;
        if (stopIdx <= 0) forward = true;
      }
      const s = route.stops[stopIdx];
      set(busRef, {
        latitude:          s.lat,
        longitude:         s.lng,
        timestamp:         serverTimestamp(),
        last_updated:      new Date().toISOString(),
        is_active:         true,
        is_simulated:      true,
        destination:       forward ? route.to : route.from,
        nearest_stop_name: s.name,
        nearest_stop_id:   s.id,
      }).catch(() => {
        // silent interval write failure
      });
    }, 4000);
  });

  // Uptime counter
  simUptimeTimer = setInterval(() => {
    const elapsed = Math.floor((Date.now() - simStartTime) / 1000);
    const val = document.getElementById('sim-uptime-val');
    if (val) val.textContent = elapsed < 60 ? `${elapsed}s` : `${Math.floor(elapsed/60)}m ${elapsed%60}s`;
  }, 1000);
}

function stopSimulation() {
  simRunning = false;
  addLog('#EF4444', 'Simulation Stopped', 'System • ' + timeNow());
  showToast('Simulation stopped — buses removed from Firebase', 'error');

  // Clear intervals
  Object.values(simIntervals).forEach(i => clearInterval(i));
  simIntervals = {};
  clearInterval(simUptimeTimer);
  simUptimeTimer = null;

  // Remove sim buses from Firebase
  Object.keys(BUS_ROUTES).forEach(line => {
    const busId  = `demo_bus_${line.replace(/\s+/g,'_').toLowerCase()}`;
    const busRef = ref(db, `buses/${line}/${busId}`);
    remove(busRef).catch(() => {});
  });

  const simUptime = document.getElementById('sim-uptime-val');
  if (simUptime) simUptime.textContent = '0s';
  updateSimUI();
}

function updateSimUI() {
  const count = simRunning ? Object.keys(BUS_ROUTES).length : 0;

  // Overview card
  const simBadge    = document.getElementById('sim-badge-overview');
  const simBtnLabel = document.getElementById('sim-btn-overview-label');
  const simBtn      = document.getElementById('sim-btn-overview');
  const simCount    = document.getElementById('sim-count-overview');
  if (simBadge)    simBadge.textContent    = simRunning ? 'LIVE' : 'v2.4.0';
  if (simCount)    simCount.textContent    = simRunning ? count : 0;
  if (simBtnLabel) simBtnLabel.textContent = simRunning ? 'Stop Simulation' : 'Lancer Simulation';
  if (simBtn) {
    simBtn.style.background = simRunning ? 'var(--error)' : 'var(--primary)';
    simBtn.style.color      = simRunning ? 'white' : 'var(--accent)';
  }

  // Simulator section
  const mainLabel  = document.getElementById('sim-main-label');
  const mainBtn    = document.getElementById('sim-main-btn');
  const pulse      = document.getElementById('sim-pulse');
  const statusLbl  = document.getElementById('sim-status-label');
  const activeCount= document.getElementById('sim-active-count');
  if (mainLabel)   mainLabel.textContent   = simRunning ? 'Stop Simulation' : 'Lancer Simulation';
  if (mainBtn) {
    mainBtn.style.background = simRunning ? 'var(--error)' : 'var(--primary)';
    mainBtn.style.color      = simRunning ? 'white' : 'var(--accent)';
  }
  if (pulse) pulse.className = simRunning ? 'sim-pulse running' : 'sim-pulse';
  if (statusLbl)   statusLbl.textContent   = simRunning ? 'Simulation Running' : 'Simulation Stopped';
  if (activeCount) activeCount.textContent = simRunning ? count : 0;

  // Stats
  const statSim = document.getElementById('stat-sim-val');
  if (statSim) statSim.textContent = simRunning ? 'ON' : 'OFF';

  // Topbar badge
  const badge = document.getElementById('topbar-live-badge');
  const lbl   = document.getElementById('topbar-live-label');
  if (simRunning) {
    if (badge) badge.classList.add('sim-live');
    if (lbl) lbl.textContent = 'SIMULATION LIVE';
  } else {
    if (badge) badge.classList.remove('sim-live');
    if (lbl) lbl.textContent = 'SYSTEM LIVE';
  }

  // Update route cards styling
  Object.keys(BUS_ROUTES).forEach(name => {
    const card = document.getElementById(`route-sim-${sanitizeId(name)}`);
    if (card) card.className = 'route-card ' + (simRunning ? 'active-route' : '');
  });
}

// ─── Diagnostics ─────────────────────────────────────────────────────────────
window.runDiagnostics = async function() {
  const btn = document.getElementById('topbar-diag-btn');
  if (btn) btn.textContent = 'Running…';
  addLog('#06B6D4', 'Running Firebase diagnostics…', 'System • ' + timeNow());

  const t0 = Date.now();
  try {
    await get(ref(db, 'buses'));
    const ms = Date.now() - t0;
    addLog('#10B981', `Diagnostics OK — Latency: ${ms}ms`, 'System • ' + timeNow());
    showToast(`All systems nominal — Latency: ${ms}ms`, 'success');

    const latEl1 = document.getElementById('fb-latency-val');
    const latEl2 = document.getElementById('overview-latency');
    if (latEl1) latEl1.textContent = `${ms}ms`;
    if (latEl2) latEl2.textContent = `${ms}ms`;
  } catch (e) {
    const msg = e.message.length > 60 ? e.message.substring(0, 60) + '…' : e.message;
    addLog('#EF4444', `Diagnostics FAILED — ${msg}`, 'System • ' + timeNow());
    showToast(`Diagnostics failed: ${msg}`, 'error');
  }
  if (btn) btn.innerHTML = `<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2"><polyline points="22 12 18 12 15 21 9 3 6 12 2 12"/></svg> Diagnostics`;
};

async function pingLatency() {
  const t0 = Date.now();
  try {
    await get(ref(db, 'buses'));
    const ms = Date.now() - t0;
    const el1 = document.getElementById('fb-latency-val');
    const el2 = document.getElementById('overview-latency');
    if (el1) el1.textContent = `${ms}ms`;
    if (el2) el2.textContent = `${ms}ms`;
  } catch (_) {}
}

// ─── Reset All Sessions ───────────────────────────────────────────────────────
window.resetAllSessions = function() {
  document.getElementById('reset-overlay').classList.remove('hidden');
};

window.closeResetModal = function() {
  document.getElementById('reset-overlay').classList.add('hidden');
};

window.closeResetOutside = function(e) {
  if (e.target === document.getElementById('reset-overlay')) closeResetModal();
};

window.confirmReset = async function() {
  closeResetModal();
  addLog('#F59E0B', 'Resetting all database sessions…', 'Admin • ' + timeNow());

  try {
    // Stop sim
    if (simRunning) stopSimulation();

    // Remove cached live sessions
    const liveSessions = cachedSessions.filter(s => !s.is_simulated);
    for (const s of liveSessions) {
      await remove(ref(db, `buses/${s.line}/${s.id}`));
    }

    // Also remove any leftover sim buses by known IDs
    for (const line of Object.keys(BUS_ROUTES)) {
      const busId = `demo_bus_${line.replace(/\s+/g,'_').toLowerCase()}`;
      await remove(ref(db, `buses/${line}/${busId}`));
    }

    addLog('#10B981', 'Reset complete — all sessions cleared', 'System • ' + timeNow());
    showToast('All sessions cleared from database', 'success');
  } catch (e) {
    const msg = e.message.includes('permission-denied')
      ? 'Permission denied — check Firebase security rules'
      : `Reset failed: ${e.message}`;
    addLog('#EF4444', msg, 'System • ' + timeNow());
    showToast(msg, 'error');
  }
};

// ─── Console ──────────────────────────────────────────────────────────────────
window.openConsole = function() {
  const overlay = document.getElementById('console-overlay');
  overlay.classList.remove('hidden');
  const body = document.getElementById('console-body');
  if (body.innerHTML === '') {
    consolePrint('[INFO] Admin console connected.', 'info');
    consolePrint('[INFO] Firebase RTDB: buss-app-dc51c-default-rtdb.europe-west1.firebasedatabase.app', 'info');
    consolePrint(`[INFO] Simulation status: ${simRunning ? 'RUNNING' : 'STOPPED'}`, 'info');
    consolePrint(`[INFO] Active routes: ${Object.keys(BUS_ROUTES).length}`, 'info');
    consolePrint('[INFO] Type "help" for available commands.', 'info');
  }
  setTimeout(() => document.getElementById('console-input').focus(), 100);
};

window.closeConsole = function() {
  document.getElementById('console-overlay').classList.add('hidden');
};

window.closeConsoleOutside = function(e) {
  if (e.target === document.getElementById('console-overlay')) closeConsole();
};

function consolePrint(text, type = 'info') {
  const body = document.getElementById('console-body');
  const line = document.createElement('span');
  line.className = `console-line con-${type}`;
  line.textContent = text;
  body.appendChild(line);
  body.scrollTop = body.scrollHeight;
}

window.handleConsoleInput = function(e) {
  if (e.key !== 'Enter') return;
  const input = document.getElementById('console-input');
  const cmd   = input.value.trim().toLowerCase();
  input.value = '';

  consolePrint(`$ ${cmd}`, 'warn');

  switch (cmd) {
    case 'help':
      consolePrint('[HELP] Available commands: help, status, ping, clear, sim start, sim stop, routes, sessions', 'info');
      break;
    case 'status':
      consolePrint(`[STATUS] Simulation: ${simRunning ? 'RUNNING' : 'STOPPED'}`, simRunning ? 'success' : 'warn');
      consolePrint(`[STATUS] Active sessions: ${cachedSessions.length}`, 'info');
      consolePrint(`[STATUS] Routes: ${Object.keys(BUS_ROUTES).length}`, 'info');
      break;
    case 'ping':
      consolePrint('[PING] Sending request to Firebase RTDB…', 'info');
      const t0 = Date.now();
      get(ref(db, 'buses')).then(() => {
        consolePrint(`[PING] Pong! Latency: ${Date.now() - t0}ms`, 'success');
      }).catch(err => consolePrint(`[PING] Error: ${err.message}`, 'error'));
      break;
    case 'clear':
      document.getElementById('console-body').innerHTML = '';
      consolePrint('[CLEAR] Console cleared.', 'info');
      break;
    case 'sim start':
      if (!simRunning) { startSimulation(); consolePrint('[SIM] Simulation started.', 'success'); }
      else consolePrint('[SIM] Simulation already running.', 'warn');
      break;
    case 'sim stop':
      if (simRunning) { stopSimulation(); consolePrint('[SIM] Simulation stopped.', 'warn'); }
      else consolePrint('[SIM] Simulation not running.', 'warn');
      break;
    case 'routes':
      Object.entries(BUS_ROUTES).forEach(([name, r]) => {
        consolePrint(`[ROUTE] ${name}: ${r.from} → ${r.to} (${r.stops.length} stops)`, 'info');
      });
      break;
    case 'sessions':
      if (cachedSessions.length === 0) consolePrint('[DB] No active sessions.', 'warn');
      else cachedSessions.forEach(s => {
        consolePrint(`[DB] ${s.line}/${s.id} — ${s.is_active ? 'ACTIVE' : 'INACTIVE'} ${s.is_simulated ? '(SIM)' : '(LIVE)'}`, 'success');
      });
      break;
    case 'cleanup':
      cleanStaleBuses();
      consolePrint('[CLEANUP] Removing stale bus data for deleted routes...', 'warn');
      break;
    default:
      consolePrint(`[ERROR] Unknown command: '${cmd}'. Type 'help' for available commands.`, 'error');
  }
};

// ─── Activity Logs ────────────────────────────────────────────────────────────
function addLog(color, title, sub) {
  activityLogs.unshift({ color, title, sub: sub || 'System • ' + timeNow(), ts: Date.now() });
  if (activityLogs.length > 50) activityLogs.pop();
  renderLogs();
  updateLogCount();
}

function renderLogs() {
  const container = document.getElementById('logs-container');
  if (!container) return;
  if (activityLogs.length === 0) {
    container.innerHTML = '<div class="session-empty">No recent activity</div>';
    return;
  }
  container.innerHTML = activityLogs.map(log => `
    <div class="log-item">
      <div class="log-dot" style="background:${log.color}"></div>
      <div class="log-content">
        <div class="log-title">${log.title}</div>
        <div class="log-sub">${log.sub}</div>
      </div>
      <div class="log-time">${formatTime(log.ts)}</div>
    </div>
  `).join('');
}

function updateLogCount() {
  const el = document.getElementById('log-count');
  if (el) el.textContent = activityLogs.length;
}

window.clearLogs = function() {
  activityLogs.length = 0;
  activityLogs.push({ color:'#10B981', title:'Logs cleared', sub:'Admin • ' + timeNow(), ts: Date.now() });
  renderLogs();
  updateLogCount();
};

// ─── Sections Navigation ──────────────────────────────────────────────────────
window.showSection = function(name) {
  document.querySelectorAll('.section').forEach(s => s.classList.remove('active'));
  document.querySelectorAll('.nav-item').forEach(n => n.classList.remove('active'));

  const section = document.getElementById(`section-${name}`);
  const navItem = document.getElementById(`nav-${name}`);
  if (section) section.classList.add('active');
  if (navItem) navItem.classList.add('active');

  const labels = {
    overview: 'Overview', simulator: 'Bus Simulator',
    firebase: 'Firebase Monitor', routes: 'Bus Routes',
    'route-manager': 'Route Manager',
    alerts: 'Alert Editor', logs: 'Activity Logs'
  };
  const topbarLabel = document.getElementById('topbar-section');
  if (topbarLabel) topbarLabel.textContent = labels[name] || name;

  // Close sidebar on mobile
  if (window.innerWidth <= 768) {
    document.getElementById('sidebar').classList.remove('open');
  }
};

window.toggleSidebar = function() {
  const sidebar = document.getElementById('sidebar');
  if (window.innerWidth <= 768) {
    sidebar.classList.toggle('open');
  } else {
    sidebar.classList.toggle('collapsed');
  }
};

window.lockPanel = function() {
  if (simRunning) stopSimulation();
  const dash = document.getElementById('dashboard');
  dash.style.opacity = '0';
  setTimeout(() => {
    dash.classList.add('hidden');
    const screen = document.getElementById('passcode-screen');
    screen.classList.remove('hidden');
    screen.style.opacity = '0';
    requestAnimationFrame(() => { screen.style.opacity = '1'; screen.style.transition = 'opacity 0.4s ease'; });
    // Reset the login form
    document.getElementById('login-user').value = '';
    document.getElementById('login-pass').value = '';
    document.getElementById('login-error').classList.add('hidden');
    document.getElementById('login-submit-btn').disabled = false;
    document.getElementById('login-btn-label').classList.remove('hidden');
    document.getElementById('login-spinner').classList.add('hidden');
    document.getElementById('login-user').classList.remove('input-error');
    document.getElementById('login-pass').classList.remove('input-error');
  }, 400);
};

window.logoutPanel = function() {
  // Stop simulation if running
  if (simRunning) stopSimulation();
  // Fade out dashboard
  const dash = document.getElementById('dashboard');
  dash.style.opacity = '0';
  dash.style.transition = 'opacity 0.4s ease';
  setTimeout(() => {
    dash.classList.add('hidden');
    dash.style.opacity = '';
    dash.style.transition = '';
    // Show login screen
    const screen = document.getElementById('passcode-screen');
    screen.classList.remove('hidden');
    screen.style.opacity = '0';
    requestAnimationFrame(() => { screen.style.opacity = '1'; screen.style.transition = 'opacity 0.4s ease'; });
    // Reset login form
    document.getElementById('login-user').value = '';
    document.getElementById('login-pass').value = '';
    document.getElementById('login-error').classList.add('hidden');
    document.getElementById('login-submit-btn').disabled = false;
    document.getElementById('login-btn-label').classList.remove('hidden');
    document.getElementById('login-spinner').classList.add('hidden');
    document.getElementById('login-user').classList.remove('input-error');
    document.getElementById('login-pass').classList.remove('input-error');
  }, 400);
  addLog('#EF4444', 'Admin logged out', 'Auth • ' + timeNow());
};

window.openNotifications = function() {
  showToast('No new notifications', 'info');
  document.getElementById('notif-dot').style.display = 'none';
};

// ─── Routes Section Builder ───────────────────────────────────────────────────
function buildRoutesSection() {
  const list = document.getElementById('routes-list');
  if (!list) return;
  list.innerHTML = Object.entries(BUS_ROUTES).map(([name, route]) => `
    <div class="route-detail-card">
      <div class="route-detail-header" onclick="toggleRouteBody('${sanitizeId(name)}')">
        <div>
          <div class="route-detail-name">${name}</div>
          <div class="route-detail-route">${route.from} → ${route.to}</div>
        </div>
        <div style="display:flex;align-items:center;gap:8px">
          <div style="font-size:0.72rem;color:var(--text-3)">${route.stops.length} stops</div>
          <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="6 9 12 15 18 9"/></svg>
        </div>
      </div>
      <div class="route-detail-body" id="route-body-${sanitizeId(name)}">
        <div class="stops-list">
          ${route.stops.map(stop => `
            <div class="stop-item">
              <div class="stop-num">${stop.id}</div>
              <div>${stop.name}</div>
              <div style="margin-left:auto;font-size:0.68rem;color:var(--text-3);font-family:'JetBrains Mono',monospace">${stop.lat.toFixed(4)}, ${stop.lng.toFixed(4)}</div>
            </div>
          `).join('')}
        </div>
      </div>
    </div>
  `).join('');
}

window.toggleRouteBody = function(id) {
  const body = document.getElementById(`route-body-${id}`);
  if (body) body.classList.toggle('open');
};

function buildSimRoutesGrid() {
  const grid = document.getElementById('sim-routes-grid');
  if (!grid) return;
  grid.innerHTML = Object.entries(BUS_ROUTES).map(([name, route]) => `
    <div class="route-card" id="route-sim-${sanitizeId(name)}">
      <div class="route-name">${name}</div>
      <div class="route-endpoints">${route.from}<br/>→ ${route.to}</div>
      <div class="route-meta">
        <div class="route-stops">${route.stops.length} stops</div>
        <div class="route-status-badge badge-off" id="sim-route-badge-${sanitizeId(name)}">IDLE</div>
      </div>
    </div>
  `).join('');
}

// ─── Utilities ────────────────────────────────────────────────────────────────
function sanitizeId(str) {
  return str.replace(/\s+/g, '_').replace(/[^a-zA-Z0-9_]/g, '');
}

function timeNow() {
  return new Date().toLocaleTimeString('fr-MA', { hour:'2-digit', minute:'2-digit' });
}

function formatTime(ts) {
  const d = new Date(ts);
  return d.toLocaleTimeString('fr-MA', { hour:'2-digit', minute:'2-digit', second:'2-digit' });
}

// ─── Toast ───────────────────────────────────────────────────────────────────
function showToast(msg, type = 'info') {
  const container = document.getElementById('toast-container');
  const toast = document.createElement('div');
  toast.className = `toast ${type}`;
  toast.innerHTML = `<div class="toast-dot"></div>${msg}`;
  container.appendChild(toast);
  setTimeout(() => toast.remove(), 3000);
}

// ─── Alert Editor ─────────────────────────────────────────────────────────────
function loadCurrentAlert() {
  const alertRef = ref(db, 'alerts/current');
  onValue(alertRef, (snap) => {
    const data = snap.val();
    if (data) {
      const titleEl   = document.getElementById('alert-title');
      const msgEl     = document.getElementById('alert-message');
      const enabledEl = document.getElementById('alert-enabled');
      if (titleEl)   titleEl.value   = data.title || '';
      if (msgEl)     msgEl.value     = data.message || '';
      if (enabledEl) enabledEl.checked = data.enabled !== false;

      updateAlertPreview();

      // Update status indicator
      const dot   = document.getElementById('alert-status-dot');
      const label = document.getElementById('alert-status-label');
      if (data.enabled !== false) {
        if (dot)   dot.style.background = 'var(--success)';
        if (label) { label.textContent = 'ALERT ACTIVE'; label.style.color = 'var(--success)'; }
      } else {
        if (dot)   dot.style.background = 'var(--text-3)';
        if (label) { label.textContent = 'ALERT DISABLED'; label.style.color = 'var(--text-3)'; }
      }

      // Last published
      if (data.published_at) {
        const d = new Date(data.published_at);
        const el = document.getElementById('alert-last-published');
        if (el) el.textContent = d.toLocaleString('fr-MA', { day:'2-digit', month:'short', year:'numeric', hour:'2-digit', minute:'2-digit' });
      }
    }
  });
}

window.updateAlertPreview = function() {
  const title   = document.getElementById('alert-title').value || 'Alert Title';
  const message = document.getElementById('alert-message').value || 'Alert message...';
  const enabled = document.getElementById('alert-enabled').checked;

  document.getElementById('alert-preview-title').textContent = title;
  document.getElementById('alert-preview-message').textContent = message;

  const badge = document.getElementById('alert-preview-badge');
  if (badge) badge.textContent = enabled ? 'LIVE PREVIEW' : 'DISABLED';

  const dot   = document.getElementById('alert-status-dot');
  const label = document.getElementById('alert-status-label');
  if (enabled) {
    if (dot)   dot.style.background = 'var(--warning)';
    if (label) { label.textContent = 'UNSAVED CHANGES'; label.style.color = 'var(--warning)'; }
  } else {
    if (dot)   dot.style.background = 'var(--text-3)';
    if (label) { label.textContent = 'ALERT DISABLED'; label.style.color = 'var(--text-3)'; }
  }
};

window.publishAlert = async function() {
  const title   = document.getElementById('alert-title').value.trim();
  const message = document.getElementById('alert-message').value.trim();
  const enabled = document.getElementById('alert-enabled').checked;

  if (!title || !message) {
    showToast('Please fill in both title and message', 'warning');
    return;
  }

  try {
    await set(ref(db, 'alerts/current'), {
      title,
      message,
      enabled,
      published_at: new Date().toISOString(),
      published_by: 'admin-web',
    });
    addLog('#10B981', `Alert published: "${title}"`, 'Admin • ' + timeNow());
    showToast('Alert published — now live on all devices!', 'success');
  } catch (err) {
    addLog('#EF4444', `Alert publish failed: ${err.message}`, 'System • ' + timeNow());
    showToast(`Failed to publish: ${err.message}`, 'error');
  }
};

window.disableAlert = async function() {
  try {
    const alertRef = ref(db, 'alerts/current');
    const snap = await get(alertRef);
    const data = snap.val() || {};
    await set(alertRef, {
      ...data,
      enabled: false,
      published_at: new Date().toISOString(),
      published_by: 'admin-web',
    });
    document.getElementById('alert-enabled').checked = false;
    updateAlertPreview();
    addLog('#F59E0B', 'Alert disabled', 'Admin • ' + timeNow());
    showToast('Alert disabled — hidden from users', 'info');
  } catch (err) {
    showToast(`Failed to disable: ${err.message}`, 'error');
  }
};

// ═══════════════════════════════════════════════════════════════════════════════
//  ROUTE MANAGER
// ═══════════════════════════════════════════════════════════════════════════════

const HARDCODED_ROUTES = JSON.parse(JSON.stringify(BUS_ROUTES));

async function loadRoutesFromFirebase() {
  try {
    const snapshot = await get(ref(db, 'routes'));
    if (!snapshot.exists()) return;
    const data = snapshot.val();
    const loaded = {};
    for (const [lineName, routeData] of Object.entries(data)) {
      if (!routeData.stops) continue;
      let stops = routeData.stops;
      if (!Array.isArray(stops)) {
        stops = Object.keys(stops).sort((a, b) => Number(a) - Number(b)).map(k => stops[k]);
      }
      stops = stops.filter(s => s !== null && s !== undefined);
      if (stops.length > 0) {
        loaded[lineName] = { from: routeData.from || '', to: routeData.to || '', stops };
      }
    }
    // Firebase is source of truth
    if (Object.keys(loaded).length > 0) {
      BUS_ROUTES = loaded;
    }
  } catch (_) { /* fallback to hardcoded */ }
}

window.seedRoutesToFirebase = async function() {
  try {
    // Merge: keep custom routes, add/overwrite with defaults
    const merged = { ...BUS_ROUTES, ...HARDCODED_ROUTES };
    await set(ref(db, 'routes'), merged);
    BUS_ROUTES = merged;
    buildRoutesSection();
    buildSimRoutesGrid();
    buildTopologyGrid();
    renderRouteManager();
    addLog('#38BDF8', `Seeded ${Object.keys(HARDCODED_ROUTES).length} default routes to Firebase`, 'Admin • ' + timeNow());
    showToast('Default routes uploaded to Firebase', 'success');
  } catch (err) {
    showToast(`Seed failed: ${err.message}`, 'error');
  }
};

function updateRouteCount() {
  const count = Object.keys(BUS_ROUTES).length;
  const el1 = document.getElementById('stat-routes-val');
  const el2 = document.getElementById('sim-routes-val');
  const el3 = document.getElementById('routes-count-label');
  if (el1) el1.textContent = count;
  if (el2) el2.textContent = count;
  if (el3) el3.textContent = count;
}

function renderRouteManager() {
  const container = document.getElementById('route-manager-list');
  if (!container) return;
  container.innerHTML = '';

  for (const [lineName, route] of Object.entries(BUS_ROUTES)) {
    container.appendChild(buildRouteCard(lineName, route));
  }
  updateRouteCount();
}

function buildRouteCard(lineName, route) {
  const card = document.createElement('div');
  card.className = 'rm-card';
  card.dataset.line = lineName;

  const stopsHtml = (route.stops || []).map((stop, idx) => `
    <tr>
      <td class="rm-col-id"><input type="number" value="${stop.id}" data-field="id" data-idx="${idx}" min="1"></td>
      <td class="rm-col-name"><input type="text" value="${escHtml(stop.name)}" data-field="name" data-idx="${idx}"></td>
      <td class="rm-col-coord"><input type="number" step="0.0001" value="${stop.lat}" data-field="lat" data-idx="${idx}"></td>
      <td class="rm-col-coord"><input type="number" step="0.0001" value="${stop.lng}" data-field="lng" data-idx="${idx}"></td>
      <td class="rm-col-actions">
        <button class="rm-stop-del-btn" onclick="removeStopFromRoute('${escAttr(lineName)}', ${idx})" title="Remove stop">
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>
        </button>
      </td>
    </tr>
  `).join('');

  card.innerHTML = `
    <div class="rm-card-header">
      <span class="rm-line-badge">${escHtml(lineName)}</span>
      <span style="font-size:0.8rem;color:var(--text-3)">${(route.stops || []).length} stops</span>
      <div class="rm-card-actions">
        <button class="btn btn-primary" onclick="saveRoute('${escAttr(lineName)}')" style="font-size:0.75rem;padding:6px 14px">
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M19 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h11l5 5v11a2 2 0 0 1-2 2z"/><polyline points="17 21 17 13 7 13 7 21"/><polyline points="7 3 7 8 15 8"/></svg>
          Save
        </button>
        <button class="btn btn-outline-red" onclick="deleteRoute('${escAttr(lineName)}')" style="font-size:0.75rem;padding:6px 14px">
          <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><polyline points="3 6 5 6 21 6"/><path d="M19 6v14a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V6m3 0V4a2 2 0 0 1 2-2h4a2 2 0 0 1 2 2v2"/></svg>
          Delete
        </button>
      </div>
    </div>
    <div class="rm-field-row">
      <div class="rm-field">
        <label>Line Name</label>
        <input type="text" value="${escHtml(lineName)}" data-field="lineName">
      </div>
      <div class="rm-field">
        <label>From (Origin)</label>
        <input type="text" value="${escHtml(route.from || '')}" data-field="from">
      </div>
      <div class="rm-field">
        <label>To (Destination)</label>
        <input type="text" value="${escHtml(route.to || '')}" data-field="to">
      </div>
    </div>
    <div class="rm-stops-header">
      <span class="rm-stops-label">Stops</span>
      <button class="rm-btn-add-stop" onclick="addStopToRoute('${escAttr(lineName)}')">
        <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><line x1="12" y1="5" x2="12" y2="19"/><line x1="5" y1="12" x2="19" y2="12"/></svg>
        Add Stop
      </button>
    </div>
    <table class="rm-stops-table">
      <thead>
        <tr>
          <th class="rm-col-id">#</th>
          <th class="rm-col-name">Stop Name</th>
          <th class="rm-col-coord">Latitude</th>
          <th class="rm-col-coord">Longitude</th>
          <th class="rm-col-actions"></th>
        </tr>
      </thead>
      <tbody>${stopsHtml}</tbody>
    </table>
  `;

  return card;
}

function escHtml(str) { const d = document.createElement('div'); d.textContent = str; return d.innerHTML; }
function escAttr(str) { return str.replace(/'/g, "\\'").replace(/"/g, '&quot;'); }

function readRouteFromCard(card) {
  const lineName = card.querySelector('[data-field="lineName"]').value.trim();
  const from = card.querySelector('[data-field="from"]').value.trim();
  const to = card.querySelector('[data-field="to"]').value.trim();
  const rows = card.querySelectorAll('.rm-stops-table tbody tr');
  const stops = [];
  rows.forEach(row => {
    stops.push({
      id: parseInt(row.querySelector('[data-field="id"]').value) || (stops.length + 1),
      name: row.querySelector('[data-field="name"]').value.trim(),
      lat: parseFloat(row.querySelector('[data-field="lat"]').value) || 0,
      lng: parseFloat(row.querySelector('[data-field="lng"]').value) || 0,
    });
  });
  return { lineName, from, to, stops };
}

window.saveRoute = async function(originalLineName) {
  const card = document.querySelector(`.rm-card[data-line="${originalLineName}"]`);
  if (!card) return;
  const { lineName, from, to, stops } = readRouteFromCard(card);

  if (!lineName) { showToast('Line name cannot be empty', 'error'); return; }
  if (stops.length === 0) { showToast('Route must have at least 1 stop', 'error'); return; }

  try {
    // If line name changed, delete old one
    if (originalLineName !== lineName && BUS_ROUTES[originalLineName]) {
      await set(ref(db, `routes/${originalLineName}`), null);
      delete BUS_ROUTES[originalLineName];
    }

    const routeData = { from, to, stops };
    await set(ref(db, `routes/${lineName}`), routeData);
    BUS_ROUTES[lineName] = routeData;

    // Rebuild dependent sections
    buildRoutesSection();
    buildSimRoutesGrid();
    buildTopologyGrid();
    renderRouteManager();

    addLog('#10B981', `Route "${lineName}" saved (${stops.length} stops)`, 'Admin • ' + timeNow());
    showToast(`Route "${lineName}" saved successfully`, 'success');
  } catch (err) {
    showToast(`Save failed: ${err.message}`, 'error');
  }
};

window.deleteRoute = async function(lineName) {
  if (!confirm(`Delete "${lineName}" and all its stops? This cannot be undone.`)) return;

  try {
    // Delete route definition
    await set(ref(db, `routes/${lineName}`), null);
    
    // Clean bus entries individually (Firebase rules require bus-level access)
    try {
      const busSnap = await get(ref(db, `buses/${lineName}`));
      if (busSnap.exists()) {
        const busData = busSnap.val();
        for (const busId of Object.keys(busData)) {
          await remove(ref(db, `buses/${lineName}/${busId}`)).catch(() => {});
        }
      }
    } catch (_) {}
    
    delete BUS_ROUTES[lineName];

    buildRoutesSection();
    buildSimRoutesGrid();
    buildTopologyGrid();
    renderRouteManager();

    addLog('#EF4444', `Route "${lineName}" deleted (route + buses cleaned)`, 'Admin • ' + timeNow());
    showToast(`Route "${lineName}" deleted`, 'info');
  } catch (err) {
    showToast(`Delete failed: ${err.message}`, 'error');
  }
};

window.addNewRoute = function() {
  const container = document.getElementById('route-manager-list');
  if (!container) return;

  const newName = `Ligne ${Object.keys(BUS_ROUTES).length + 1}`;
  const newRoute = {
    from: '',
    to: '',
    stops: [{ id: 1, name: 'New Stop', lat: 30.42, lng: -9.60 }],
  };

  BUS_ROUTES[newName] = newRoute;
  const card = buildRouteCard(newName, newRoute);
  card.classList.add('rm-card-new');
  container.insertBefore(card, container.firstChild);
  card.scrollIntoView({ behavior: 'smooth', block: 'center' });
  card.querySelector('[data-field="lineName"]').focus();
};

window.addStopToRoute = function(lineName) {
  const card = document.querySelector(`.rm-card[data-line="${lineName}"]`);
  if (!card) return;

  const tbody = card.querySelector('.rm-stops-table tbody');
  const rowCount = tbody.querySelectorAll('tr').length;
  const newIdx = rowCount;
  const lastRow = tbody.querySelector('tr:last-child');
  const lastLat = lastRow ? parseFloat(lastRow.querySelector('[data-field="lat"]').value) || 30.42 : 30.42;
  const lastLng = lastRow ? parseFloat(lastRow.querySelector('[data-field="lng"]').value) || -9.60 : -9.60;

  const tr = document.createElement('tr');
  tr.innerHTML = `
    <td class="rm-col-id"><input type="number" value="${newIdx + 1}" data-field="id" data-idx="${newIdx}" min="1"></td>
    <td class="rm-col-name"><input type="text" value="" data-field="name" data-idx="${newIdx}" placeholder="Stop name"></td>
    <td class="rm-col-coord"><input type="number" step="0.0001" value="${lastLat}" data-field="lat" data-idx="${newIdx}"></td>
    <td class="rm-col-coord"><input type="number" step="0.0001" value="${lastLng}" data-field="lng" data-idx="${newIdx}"></td>
    <td class="rm-col-actions">
      <button class="rm-stop-del-btn" onclick="removeStopFromRoute('${escAttr(lineName)}', ${newIdx})" title="Remove stop">
        <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>
      </button>
    </td>
  `;
  tbody.appendChild(tr);
  tr.querySelector('[data-field="name"]').focus();
};

window.removeStopFromRoute = function(lineName, stopIdx) {
  const card = document.querySelector(`.rm-card[data-line="${lineName}"]`);
  if (!card) return;

  const rows = card.querySelectorAll('.rm-stops-table tbody tr');
  if (rows.length <= 1) { showToast('Route must have at least 1 stop', 'error'); return; }
  if (rows[stopIdx]) rows[stopIdx].remove();
};
