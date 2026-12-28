const REFRESH_MS = 30000;
const TICK_MS = 1000;
let state = { generated_at: null, timezone: "Asia/Karachi", environments: [] };

function fmtLocalTime(tz) {
  const now = new Date();
  const opts = { timeZone: tz, hour12: false, hour: "2-digit", minute: "2-digit", second: "2-digit" };
  return new Intl.DateTimeFormat("en-GB", opts).format(now);
}

function tickClock() {
  document.getElementById("current-time").textContent = fmtLocalTime(state.timezone || "Asia/Karachi");
  document.getElementById("current-tz").textContent = state.timezone || "Asia/Karachi";
}

function computeNextAction(env) {
  // Simple display logic based on current state + tags
  if (env.current_state === "running") {
    return { action: "Pending Stop", time: env.stop_at || null };
  }
  if (env.current_state === "stopped") {
    return { action: "Pending Start", time: env.start_at || null };
  }
  return { action: "—", time: null };
}

function countdownTo(isoString) {
  if (!isoString) return "—";
  const target = new Date(isoString).getTime();
  const now = Date.now();
  const diff = target - now;
  if (isNaN(diff)) return "—";
  const abs = Math.abs(diff);
  const h = Math.floor(abs / 3600000);
  const m = Math.floor((abs % 3600000) / 60000);
  const s = Math.floor((abs % 60000) / 1000);
  const sign = diff >= 0 ? "" : "-";
  return `${sign}${String(h).padStart(2,"0")}h ${String(m).padStart(2,"0")}m ${String(s).padStart(2,"0")}s`;
}

function statusBadge(stateStr) {
  const s = (stateStr || "").toLowerCase();
  if (s === "running") return `<span class="badge running">Running</span>`;
  if (s === "stopped") return `<span class="badge stopped">Stopped</span>`;
  if (s.includes("pending")) return `<span class="badge pending">Pending</span>`;
  if (s === "destroyed") return `<span class="badge destroy">Destroyed</span>`;
  return `<span class="badge stopped">${stateStr || "unknown"}</span>`;
}

function render() {
  const tbody = document.getElementById("env-body");
  const envs = state.environments || [];
  if (!envs.length) {
    tbody.innerHTML = `<tr><td colspan="11">No environments found in status.json</td></tr>`;
    return;
  }
  tbody.innerHTML = envs.map(env => {
    const next = computeNextAction(env);
    const destructionStatus =
      env.current_state === "destroyed" ? "Destroyed"
      : env.auto_destroy === "true" && env.destroy_approved === "true"
        ? "Scheduled for Destruction (if expired)"
        : env.auto_destroy === "true" && env.destroy_approved !== "true"
          ? "Awaiting Approval"
          : "Protected (AutoDestroy=false)";
    return `
      <tr>
        <td>${env.environment || "-"}</td>
        <td><code>${env.instance_id || "-"}</code></td>
        <td>${statusBadge(env.current_state)}</td>
        <td>${env.schedule || "-"}</td>
        <td>${env.start_at || "-"} / ${env.stop_at || "-"}</td>
        <td>${next.action}</td>
        <td>${next.time || "-"}</td>
        <td>${countdownTo(env.expires_at)} <small style="color:#94a3b8">(to expiry)</small></td>
        <td>${env.expires_at || "-"}</td>
        <td>${destructionStatus}</td>
        <td>${env.last_action_result || "ok"}</td>
      </tr>
    `;
  }).join("");
}

async function loadStatus() {
  try {
    const res = await fetch("data/status.json?ts=" + Date.now(), { cache: "no-store" });
    if (!res.ok) throw new Error("HTTP " + res.status);
    const data = await res.json();
    state = data;
    document.getElementById("last-refresh").textContent = data.generated_at || new Date().toISOString();
    render();
  } catch (e) {
    document.getElementById("env-body").innerHTML =
      `<tr><td colspan="11">Failed to load status.json: ${e.message}</td></tr>`;
  }
}

function updateCountdowns() {
  // Re-render only the countdown column every second
  const rows = document.querySelectorAll("#env-body tr");
  rows.forEach((tr, i) => {
    const env = (state.environments || [])[i];
    if (!env) return;
    const cells = tr.querySelectorAll("td");
    if (cells.length >= 8) {
      cells[7].textContent = countdownTo(env.expires_at) + " ";
      const small = document.createElement("small");
      small.style.color = "#94a3b8";
      small.textContent = "(to expiry)";
      cells[7].appendChild(small);
    }
  });
}

tickClock();
loadStatus();
render();
setInterval(tickClock, TICK_MS);
setInterval(updateCountdowns, TICK_MS);
setInterval(loadStatus, REFRESH_MS);
