# panel-admin

> Web-based Admin Command Center for the **Fin Tobis?** Agadir Bus Transit app.

A real-time admin dashboard connected to Firebase RTDB — control bus simulations, monitor live sessions, and manage the Agadir metropolitan transit network from any browser.

## 🚀 Features

- 🔐 **Secure login** — username & password authentication
- 🚌 **Bus Simulator** — start/stop virtual buses writing live GPS positions to Firebase RTDB
- 🔥 **Firebase Monitor** — real-time session list, latency ping, reset all sessions
- 🗺️ **Bus Routes** — all 6 Agadir lines with stops and GPS coordinates
- 📋 **Activity Logs** — timestamped admin action log
- 💻 **System Console** — terminal UI with live Firebase stream (`help`, `status`, `ping`, `sim start/stop`, etc.)
- 📊 **Live Network Topology** — per-route node status (LIVE / SIM / OFF)

## ⚙️ Setup

### 1. Clone the repo
```bash
git clone https://github.com/Somik4/panel-admin.git
cd panel-admin
```

### 2. Add your Firebase config
```bash
cp config.example.js config.js
```
Edit `config.js` and fill in your Firebase project credentials and admin credentials.

### 3. Serve locally
```bash
# With Node.js (no install needed)
node -e "const h=require('http'),fs=require('fs'),path=require('path');const mime={'.html':'text/html','.css':'text/css','.js':'application/javascript'};h.createServer((q,r)=>{const f=path.join(__dirname,q.url==='/'?'index.html':q.url.split('?')[0]);const ext=path.extname(f);try{r.writeHead(200,{'Content-Type':mime[ext]||'text/plain'});fs.createReadStream(f).pipe(r);}catch(e){r.writeHead(204);r.end();}}).listen(8080,()=>console.log('http://localhost:8080'));"

# Or with Python
python -m http.server 8080
```

Open **http://localhost:8080**

> ⚠️ Must be served over HTTP — ES Modules don't work with `file://` URLs.

## 🔒 Security

- `config.js` is listed in `.gitignore` and **never committed** to the repo
- Use `config.example.js` as a template — it contains no real credentials
- Credentials are loaded at runtime from the local `config.js` only

## 🛰️ Firebase Connection

Connects to Firebase Realtime Database. The same project used by the Flutter mobile app — changes are shared in real time between both clients.

## 📁 File Structure

```
panel-admin/
├── index.html          # Full page structure & UI
├── style.css           # Dark theme styles
├── app.js              # Firebase logic + simulation engine
├── config.example.js   # ✅ Template — safe to commit
├── config.js           # ❌ GITIGNORED — your real credentials
└── vercel.json         # Vercel deployment config
```

## 🚢 Deploy to Vercel

```bash
npx vercel --prod
```

---

Built with ❤️ for the Agadir transit system — **EFET 2026**
