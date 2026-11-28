const express = require("express");
const path = require("path");

const app = express();
const PORT = process.env.PORT || 3000;
const SESSION_TTL_MS = 10 * 60 * 1000; // 10 minutes

app.use(express.json({ limit: "256kb" }));
app.use(express.static(path.join(__dirname, "public")));

// In-memory store: code -> { updatedAt, heroes: [...] }
const sessions = new Map();

function cleanCode(raw) {
  return String(raw || "")
    .toUpperCase()
    .replace(/[^A-Z0-9]/g, "")
    .slice(0, 6);
}

// Cleanup expired sessions every 60s
setInterval(() => {
  const now = Date.now();
  for (const [code, sess] of sessions.entries()) {
    if (now - sess.updatedAt > SESSION_TTL_MS) {
      sessions.delete(code);
    }
  }
}, 60 * 1000).unref();

// iOS dylib posts live match coordinates here
app.post("/api/sessions/:code/update", (req, res) => {
  const code = cleanCode(req.params.code);
  if (code.length !== 6) {
    return res.status(400).json({ ok: false, error: "Invalid code" });
  }
  const heroes = Array.isArray(req.body?.heroes) ? req.body.heroes : [];
  sessions.set(code, {
    code,
    updatedAt: Date.now(),
    matchTime: Number(req.body?.matchTime || 0),
    heroes,
  });
  res.json({ ok: true, code });
});

// Web client checks session & fetches latest snapshot
app.get("/api/sessions/:code/snapshot", (req, res) => {
  const code = cleanCode(req.params.code);
  const sess = sessions.get(code);
  if (!sess || Date.now() - sess.updatedAt > SESSION_TTL_MS) {
    return res.status(404).json({ ok: false, error: "Not found" });
  }
  res.json({ ok: true, ...sess });
});

// Fallback form submit without JS
app.get("/go", (req, res) => {
  const code = cleanCode(req.query.code);
  if (code.length === 6 && sessions.has(code)) {
    return res.redirect(`/m/${code}`);
  }
  res.redirect("/?e=1");
});

// Map viewer route
app.get("/m/:code", (req, res) => {
  const code = cleanCode(req.params.code);
  if (code.length !== 6) {
    return res.redirect("/?e=1");
  }
  res.sendFile(path.join(__dirname, "public", "map.html"));
});

app.listen(PORT, () => {
  console.log(`TRBAO Share Map listening on port ${PORT}`);
});
