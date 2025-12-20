$ErrorActionPreference = "Stop"

$Project = "meshgate-ui"

# 1) Create Vite React+TS project
if (Test-Path $Project) {
  Write-Host "Folder $Project already exists. Delete it or choose another name." -ForegroundColor Yellow
  exit 1
}

npm create vite@latest $Project -- --template react-ts
Set-Location $Project

# 2) Install deps
npm install
npm install react-router-dom

# 3) Create folders
New-Item -ItemType Directory -Force -Path "src\pages" | Out-Null
New-Item -ItemType Directory -Force -Path "src\services" | Out-Null

# 4) Write files
@'
import React from "react";
import ReactDOM from "react-dom/client";
import { BrowserRouter } from "react-router-dom";
import App from "./App";
import "./styles.css";

ReactDOM.createRoot(document.getElementById("root")!).render(
  <React.StrictMode>
    <BrowserRouter>
      <App />
    </BrowserRouter>
  </React.StrictMode>
);
'@ | Set-Content -Encoding UTF8 "src\main.tsx"

@'
import { NavLink, Route, Routes } from "react-router-dom";
import RoomsPage from "./pages/RoomsPage";
import DevicesPage from "./pages/DevicesPage";
import LogsPage from "./pages/LogsPage";
import SettingsPage from "./pages/SettingsPage";

export default function App() {
  return (
    <div className="app">
      <aside className="sidebar">
        <div className="sidebar-title">Rooms</div>

        <div className="nest-card active-room">
          <div className="nest-header-row">
            <div className="nest-name">WG-0</div>
            <div className="nest-chip active">Active</div>
          </div>
          <div className="nest-footer-row">
            <span>Devices: 6</span>
            <span>Type: Mixed</span>
          </div>
        </div>

        <div className="nest-card">
          <div className="nest-header-row">
            <div className="nest-name">WG-1</div>
            <div className="nest-chip inactive">Inactive</div>
          </div>
          <div className="nest-footer-row">
            <span>Devices: 0</span>
            <span>Type: Mixed</span>
          </div>
        </div>

        <div className="sidebar-hint">
          Пока это статический список. В Rooms он станет живым.
        </div>
      </aside>

      <header className="topbar">
        <nav className="top-tabs">
          <NavLink className={({ isActive }) => "top-tab" + (isActive ? " active-tab" : "")} to="/">
            Rooms
          </NavLink>
          <NavLink className={({ isActive }) => "top-tab" + (isActive ? " active-tab" : "")} to="/devices">
            Devices
          </NavLink>
          <NavLink className={({ isActive }) => "top-tab" + (isActive ? " active-tab" : "")} to="/logs">
            Logs
          </NavLink>
          <NavLink className={({ isActive }) => "top-tab" + (isActive ? " active-tab" : "")} to="/settings">
            Settings
          </NavLink>
        </nav>

        <div className="admin-block">
          <div className="admin-circle" />
          <div className="admin-label">Administrator</div>
          <div className="logout">Log out</div>
        </div>
      </header>

      <main className="main">
        <Routes>
          <Route path="/" element={<RoomsPage />} />
          <Route path="/devices" element={<DevicesPage />} />
          <Route path="/logs" element={<LogsPage />} />
          <Route path="/settings" element={<SettingsPage />} />
        </Routes>
      </main>
    </div>
  );
}
'@ | Set-Content -Encoding UTF8 "src\App.tsx"

@'
export type RoomId = string;
export type DeviceId = string;

export type Device = {
  id: DeviceId;
  name: string;
  group: "PC" | "PR" | "Other";
  os: "Windows" | "Linux" | "macOS" | "Unknown";
  status: "online" | "offline" | "warning";
};

export type Room = {
  id: RoomId;
  name: string;
  status: "active" | "inactive";
  temporary: boolean;
  memberDeviceIds: DeviceId[];
};

export type LogEvent = {
  id: string;
  ts: string;
  level: "info" | "warn";
  message: string;
};
'@ | Set-Content -Encoding UTF8 "src\types.ts"

@'
import type { Device, LogEvent, Room } from "../types";

const LS_KEY = "meshgate_mock_state_v1";

type State = {
  rooms: Room[];
  devices: Device[];
  logs: LogEvent[];
};

function nowIso() {
  return new Date().toISOString();
}

function seed(): State {
  const devices: Device[] = [
    { id: "pc-1", name: "PC-1", group: "PC", os: "Windows", status: "online" },
    { id: "pc-2", name: "PC-2", group: "PC", os: "Linux", status: "online" },
    { id: "pc-3", name: "PC-3", group: "PC", os: "Windows", status: "offline" },
    { id: "pc-4", name: "PC-4", group: "PC", os: "Windows", status: "online" },
    { id: "pc-5", name: "PC-5", group: "PC", os: "Windows", status: "online" },
    { id: "pc-6", name: "PC-6", group: "PC", os: "Linux", status: "warning" },
    { id: "pc-7", name: "PC-7", group: "PC", os: "Unknown", status: "offline" },
    { id: "pc-8", name: "PC-8", group: "PC", os: "Windows", status: "online" },

    { id: "pr-1", name: "PR-1", group: "PR", os: "Unknown", status: "online" },
    { id: "pr-2", name: "PR-2", group: "PR", os: "Unknown", status: "online" },
    { id: "pr-3", name: "PR-3", group: "PR", os: "Unknown", status: "offline" },
    { id: "pr-4", name: "PR-4", group: "PR", os: "Unknown", status: "online" },
    { id: "pr-5", name: "PR-5", group: "PR", os: "Unknown", status: "online" },
    { id: "pr-6", name: "PR-6", group: "PR", os: "Unknown", status: "offline" },
    { id: "pr-7", name: "PR-7", group: "PR", os: "Unknown", status: "online" },
    { id: "pr-8", name: "PR-8", group: "PR", os: "Unknown", status: "online" },
  ];

  const rooms: Room[] = [
    {
      id: "wg-0",
      name: "WG-0",
      status: "active",
      temporary: false,
      memberDeviceIds: ["pc-2", "pc-4", "pc-6", "pr-2", "pr-5", "pr-7"],
    },
    {
      id: "wg-1",
      name: "WG-1",
      status: "inactive",
      temporary: false,
      memberDeviceIds: [],
    },
  ];

  const logs: LogEvent[] = [
    { id: "l1", ts: nowIso(), level: "info", message: "Mock backend started." },
  ];

  return { rooms, devices, logs };
}

function loadState(): State {
  const raw = localStorage.getItem(LS_KEY);
  if (!raw) return seed();
  try {
    return JSON.parse(raw) as State;
  } catch {
    return seed();
  }
}

function saveState(s: State) {
  localStorage.setItem(LS_KEY, JSON.stringify(s));
}

function pushLog(s: State, level: LogEvent["level"], message: string) {
  s.logs.unshift({ id: crypto.randomUUID(), ts: nowIso(), level, message });
}

export async function apiGetRooms(): Promise<Room[]> {
  return loadState().rooms;
}

export async function apiGetDevices(): Promise<Device[]> {
  return loadState().devices;
}

export async function apiGetLogs(): Promise<LogEvent[]> {
  return loadState().logs;
}

export async function apiUpdateRoomMembers(roomId: string, memberDeviceIds: string[]): Promise<Room> {
  const s = loadState();
  const room = s.rooms.find(r => r.id === roomId);
  if (!room) throw new Error("Room not found");

  room.memberDeviceIds = memberDeviceIds;
  room.status = memberDeviceIds.length > 0 ? "active" : "inactive";

  pushLog(s, "info", `Room ${room.name}: members updated (${memberDeviceIds.length}).`);
  saveState(s);
  return room;
}

export async function apiSetRoomTemporary(roomId: string, temporary: boolean): Promise<Room> {
  const s = loadState();
  const room = s.rooms.find(r => r.id === roomId);
  if (!room) throw new Error("Room not found");

  room.temporary = temporary;
  pushLog(s, "info", `Room ${room.name}: temporary = ${temporary}.`);
  saveState(s);
  return room;
}

export async function apiResetMock(): Promise<void> {
  saveState(seed());
}
'@ | Set-Content -Encoding UTF8 "src\services\mockApi.ts"

@'
import { useEffect, useMemo, useState } from "react";
import type { Device, Room } from "../types";
import {
  apiGetDevices,
  apiGetRooms,
  apiResetMock,
  apiSetRoomTemporary,
  apiUpdateRoomMembers
} from "../services/mockApi";

function StatusDot({ s }: { s: Device["status"] }) {
  const cls =
    s === "online" ? "dot online" :
    s === "warning" ? "dot warning" :
    "dot offline";
  return <span className={cls} title={s} />;
}

export default function RoomsPage() {
  const [rooms, setRooms] = useState<Room[]>([]);
  const [devices, setDevices] = useState<Device[]>([]);
  const [activeRoomId, setActiveRoomId] = useState<string>("wg-0");
  const [filter, setFilter] = useState("");
  const [draftMembers, setDraftMembers] = useState<string[]>([]);
  const [temp, setTemp] = useState(false);

  useEffect(() => {
    (async () => {
      const [r, d] = await Promise.all([apiGetRooms(), apiGetDevices()]);
      setRooms(r);
      setDevices(d);
      const rr = r.find(x => x.id === activeRoomId) ?? r[0];
      if (rr) {
        setActiveRoomId(rr.id);
        setDraftMembers(rr.memberDeviceIds);
        setTemp(rr.temporary);
      }
    })();
  }, []);

  const activeRoom = useMemo(
    () => rooms.find(r => r.id === activeRoomId),
    [rooms, activeRoomId]
  );

  useEffect(() => {
    if (!activeRoom) return;
    setDraftMembers(activeRoom.memberDeviceIds);
    setTemp(activeRoom.temporary);
  }, [activeRoomId, activeRoom?.memberDeviceIds, activeRoom?.temporary]);

  const filteredDevices = useMemo(() => {
    const q = filter.trim().toLowerCase();
    if (!q) return devices;
    return devices.filter(d => d.name.toLowerCase().includes(q));
  }, [devices, filter]);

  const groups = useMemo(() => {
    const byGroup: Record<string, Device[]> = {};
    for (const d of filteredDevices) {
      byGroup[d.group] ??= [];
      byGroup[d.group].push(d);
    }
    return byGroup;
  }, [filteredDevices]);

  function toggleMember(deviceId: string) {
    setDraftMembers(prev =>
      prev.includes(deviceId) ? prev.filter(x => x !== deviceId) : [...prev, deviceId]
    );
  }

  async function apply() {
    if (!activeRoom) return;
    await apiUpdateRoomMembers(activeRoom.id, draftMembers);
    setRooms(await apiGetRooms());
  }

  async function toggleTemporary() {
    if (!activeRoom) return;
    const next = !temp;
    setTemp(next);
    await apiSetRoomTemporary(activeRoom.id, next);
    setRooms(await apiGetRooms());
  }

  async function reset() {
    await apiResetMock();
    const [r, d] = await Promise.all([apiGetRooms(), apiGetDevices()]);
    setRooms(r);
    setDevices(d);
    setActiveRoomId("wg-0");
  }

  function toggleAllInFilter() {
    const ids = filteredDevices.map(d => d.id);
    const allSelected = ids.every(id => draftMembers.includes(id));
    setDraftMembers(prev => {
      const set = new Set(prev);
      if (allSelected) ids.forEach(id => set.delete(id));
      else ids.forEach(id => set.add(id));
      return Array.from(set);
    });
  }

  return (
    <div className="page">
      <div className="room-window">
        <div className="room-titlebar">
          <div className="room-title-left">
            <div className="room-title-text">{activeRoom?.name ?? "—"}</div>
            <div className={"room-status-chip " + (activeRoom?.status === "active" ? "chip-ok" : "chip-off")}>
              {activeRoom?.status ?? "—"}
            </div>
          </div>
          <div className="room-controls">
            <button className="room-control-btn" onClick={reset} title="Reset mock">↺</button>
            <div className="room-control-btn">–</div>
            <div className="room-control-btn">□</div>
          </div>
        </div>

        <div className="room-content clearfix">
          <div className="room-left">
            <div className="btn btn-primary">Add group</div>
            <div className="btn">Edit group</div>

            <div className="btn btn-wide">
              <span>Select by filter</span>
              <button onClick={toggleAllInFilter} style={{ marginTop: 4, fontSize: 11 }}>
                Toggle
              </button>
            </div>

            <div className="btn btn-wide">
              <span className="room-temp-label">Temporary room</span>
              <label style={{ fontSize: 12, marginTop: 4 }}>
                <input type="checkbox" checked={temp} onChange={toggleTemporary} /> Auto-disable
              </label>
            </div>

            <div className="btn btn-primary" onClick={apply}>Apply changes</div>

            <div className="btn btn-secondary" style={{ marginTop: 10 }}>
              <div style={{ fontWeight: "bold", marginBottom: 4 }}>Rooms</div>
              <div className="room-list">
                {rooms.map(r => (
                  <div
                    key={r.id}
                    className={"room-list-item " + (r.id === activeRoomId ? "selected" : "")}
                    onClick={() => setActiveRoomId(r.id)}
                  >
                    <span>{r.name}</span>
                    <span className={"mini-chip " + (r.status === "active" ? "mini-ok" : "mini-off")}>
                      {r.status}
                    </span>
                  </div>
                ))}
              </div>
            </div>
          </div>

          <div className="room-right">
            <div className="room-filter-bar">
              <input
                type="text"
                value={filter}
                onChange={(e) => setFilter(e.target.value)}
                placeholder="Filter devices by name..."
              />
              <div className="room-filter-info">
                Selected devices: {draftMembers.length} / {devices.length}
              </div>
            </div>

            {Object.entries(groups).map(([groupName, list]) => (
              <div className="group-block" key={groupName}>
                <div className="group-title">{groupName}-GROUP</div>

                <div className="device-grid">
                  {list.map(d => {
                    const checked = draftMembers.includes(d.id);
                    return (
                      <div key={d.id} className={"device-card " + (checked ? "selected" : "")}>
                        <div className="device-card-top">
                          <div className="device-name">
                            <StatusDot s={d.status} /> {d.name}
                          </div>
                          <div className="device-meta">{d.os}</div>
                        </div>

                        <div className="device-card-bottom">
                          <label className="device-toggle">
                            <input
                              type="checkbox"
                              checked={checked}
                              onChange={() => toggleMember(d.id)}
                            />
                            In room
                          </label>
                        </div>
                      </div>
                    );
                  })}
                </div>
              </div>
            ))}

            <div className="room-footer">
              Это UI с мок‑данными: Apply сохраняет состояние в localStorage и пишет лог.
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
'@ | Set-Content -Encoding UTF8 "src\pages\RoomsPage.tsx"

@'
import { useEffect, useState } from "react";
import type { Device } from "../types";
import { apiGetDevices } from "../services/mockApi";

export default function DevicesPage() {
  const [devices, setDevices] = useState<Device[]>([]);
  useEffect(() => { apiGetDevices().then(setDevices); }, []);

  return (
    <div className="page">
      <h2 style={{ marginTop: 0 }}>Devices</h2>
      <div className="devices-list">
        {devices.map(d => (
          <div key={d.id} className="device-row">
            <span className={"dot " + d.status} />
            <span style={{ width: 140, fontWeight: "bold" }}>{d.name}</span>
            <span style={{ width: 90 }}>{d.group}</span>
            <span style={{ width: 110 }}>{d.os}</span>
            <span style={{ opacity: 0.8 }}>{d.status}</span>
          </div>
        ))}
      </div>
    </div>
  );
}
'@ | Set-Content -Encoding UTF8 "src\pages\DevicesPage.tsx"

@'
import { useEffect, useState } from "react";
import type { LogEvent } from "../types";
import { apiGetLogs } from "../services/mockApi";

export default function LogsPage() {
  const [logs, setLogs] = useState<LogEvent[]>([]);
  useEffect(() => { apiGetLogs().then(setLogs); }, []);

  return (
    <div className="page">
      <h2 style={{ marginTop: 0 }}>Logs</h2>
      <div className="logs">
        {logs.map(l => (
          <div key={l.id} className={"log-line " + l.level}>
            <span className="log-ts">{l.ts}</span>
            <span className="log-msg">{l.message}</span>
          </div>
        ))}
      </div>
      <div style={{ marginTop: 10, opacity: 0.8 }}>
        Логи обновятся после Apply на вкладке Rooms (пока без авто-refresh).
      </div>
    </div>
  );
}
'@ | Set-Content -Encoding UTF8 "src\pages\LogsPage.tsx"

@'
export default function SettingsPage() {
  return (
    <div className="page">
      <h2 style={{ marginTop: 0 }}>Settings</h2>
      <div className="card">
        Тут будут: домен панели, MFA, ключи, интеграции и т.д. (пока заглушка).
      </div>
    </div>
  );
}
'@ | Set-Content -Encoding UTF8 "src\pages\SettingsPage.tsx"

@'
/* Layout */
.app { min-height: 100vh; }
.sidebar {
  position: fixed; left: 0; top: 0; bottom: 0;
  width: 220px; background: #edf0f7; border-right: 2px solid #c0c5d0;
  padding: 12px 10px;
}
.sidebar-title {
  font-size: 22px; font-weight: bold; text-align: center;
  margin-bottom: 16px; padding-bottom: 6px; border-bottom: 2px solid #c0c5d0;
}
.sidebar-hint { margin-top: 10px; font-size: 12px; opacity: 0.75; }

.topbar {
  margin-left: 220px;
  height: 56px;
  display: flex; align-items: center;
  padding: 10px 20px;
  background: #f6f6f6; border-bottom: 2px solid #c0c5d0;
}
.top-tabs { display: flex; gap: 4px; flex: 1; }
.top-tab {
  display: inline-block;
  border: 1px solid #888;
  background: #fff;
  padding: 6px 16px;
  min-width: 100px;
  border-radius: 3px;
  text-decoration: none;
  color: #111;
}
.top-tab:hover { background: #ececec; }
.active-tab { background: #d9e6ff; border-color: #476fbe; font-weight: bold; }

.admin-block { display: flex; align-items: center; gap: 10px; margin-right: 20px; }
.admin-circle { width: 30px; height: 30px; border-radius: 50%; background: #257bd8; }
.admin-label { border: 1px solid #000; padding: 4px 10px; background: #fff; font-weight: bold; font-size: 14px; }
.logout { margin-left: 8px; font-size: 14px; cursor: pointer; text-decoration: underline; }

.main { margin-left: 220px; padding: 16px 20px; background: #e2e2e2; min-height: calc(100vh - 56px); }
.page { max-width: 1100px; margin: 0 auto; }

/* Sidebar cards */
.nest-card {
  display: flex; flex-direction: column; gap: 4px;
  background: #f5a24a; border-radius: 4px; margin-bottom: 12px;
  padding: 8px; border: 2px solid #b96b1f;
}
.nest-header-row { display: flex; justify-content: space-between; align-items: center; }
.nest-name { font-size: 18px; font-weight: bold; }
.nest-chip { font-size: 11px; padding: 2px 6px; border-radius: 10px; color: #fff; }
.nest-chip.active { background: #3a9b3a; }
.nest-chip.inactive { background: #b01010; }
.nest-footer-row { display: flex; justify-content: space-between; font-size: 12px; padding-top: 2px; opacity: 0.85; }
.active-room { background: #ffbb66; }

/* Room Window */
.room-window { width: 980px; margin: 0 auto; background: #c96b1a; border: 3px solid #8a3a00; border-radius: 4px; box-shadow: 0 2px 6px rgba(0,0,0,0.25); }
.room-titlebar { display: flex; align-items: center; justify-content: space-between; padding: 6px 8px; border-bottom: 3px solid #8a3a00; }
.room-title-left { display: flex; align-items: baseline; gap: 8px; }
.room-title-text { font-size: 20px; font-weight: bold; }
.room-status-chip { font-size: 11px; padding: 2px 6px; border-radius: 10px; color: #fff; }
.chip-ok { background: #3a9b3a; }
.chip-off { background: #777; }

.room-controls { display: flex; gap: 4px; }
.room-control-btn { width: 28px; height: 22px; border: 2px solid #000; background: #f7f7f7; text-align: center; line-height: 18px; cursor: pointer; }

.room-content { padding: 10px; }
.room-left { float: left; width: 220px; display: flex; flex-direction: column; gap: 8px; }
.room-right { margin-left: 232px; }

.btn { border: 2px solid #000; background: #f7f7f7; padding: 6px 4px; text-align: center; cursor: pointer; font-size: 13px; border-radius: 2px; }
.btn-primary { background: #ffdd9a; }
.btn-secondary { background: #f2f2f2; }
.btn-wide { min-height: 48px; display: flex; flex-direction: column; align-items: center; justify-content: center; gap: 2px; }
.room-temp-label { font-size: 12px; }

.room-list { display: flex; flex-direction: column; gap: 6px; margin-top: 6px; }
.room-list-item {
  display: flex; justify-content: space-between; align-items: center;
  border: 1px solid #999; padding: 6px 8px; border-radius: 3px;
  cursor: pointer; background: #fff;
}
.room-list-item.selected { background: #d9e6ff; border-color: #476fbe; }

.mini-chip { font-size: 11px; padding: 2px 6px; border-radius: 10px; color: #fff; }
.mini-ok { background: #3a9b3a; }
.mini-off { background: #777; }

.room-filter-bar { display: flex; align-items: center; justify-content: space-between; margin-bottom: 10px; }
.room-filter-bar input { padding: 6px 8px; border-radius: 3px; border: 1px solid #777; width: 260px; font-size: 13px; }
.room-filter-info { font-size: 13px; opacity: 0.9; }

.group-block { border-top: 2px solid #000; padding-top: 8px; margin-bottom: 14px; background: #f8f8f8; border-radius: 2px; padding: 8px; }
.group-title { font-size: 16px; font-weight: bold; margin-bottom: 8px; }

.device-grid { display: grid; grid-template-columns: repeat(4, 1fr); gap: 8px; }
.device-card { background: #fff; border: 2px solid #000; border-radius: 3px; padding: 8px; }
.device-card.selected { background: #fff3dc; }
.device-card-top { display: flex; justify-content: space-between; align-items: center; gap: 10px; }
.device-name { font-weight: bold; }
.device-meta { font-size: 12px; opacity: 0.75; }
.device-card-bottom { margin-top: 8px; display: flex; justify-content: flex-end; }
.device-toggle { font-size: 13px; display: flex; gap: 6px; align-items: center; }

.room-footer { margin-top: 6px; font-size: 13px; padding: 6px 8px; background: #f0e2d4; border-radius: 2px; }

/* Devices page */
.devices-list { background: #fff; border: 1px solid #aaa; border-radius: 4px; padding: 10px; }
.device-row { display: flex; align-items: center; gap: 10px; padding: 6px 0; border-bottom: 1px solid #eee; }
.device-row:last-child { border-bottom: none; }

/* Logs */
.logs { background: #fff; border: 1px solid #aaa; border-radius: 4px; padding: 10px; }
.log-line { display: grid; grid-template-columns: 260px 1fr; gap: 10px; padding: 6px 0; border-bottom: 1px solid #eee; }
.log-line:last-child { border-bottom: none; }
.log-line.warn { background: #fff7e0; }
.log-ts { font-family: monospace; font-size: 12px; opacity: 0.85; }
.log-msg { font-size: 13px; }

/* Status dots */
.dot { display: inline-block; width: 10px; height: 10px; border-radius: 50%; margin-right: 6px; vertical-align: middle; }
.dot.online { background: #3a9b3a; }
.dot.offline { background: #777; }
.dot.warning { background: #e1a400; }

/* Helpers */
.clearfix::after { content: ""; display: block; clear: both; }
.card { background:#fff; border:1px solid #aaa; border-radius:4px; padding:10px; }
'@ | Set-Content -Encoding UTF8 "src\styles.css"

Write-Host "Done. Run: npm run dev" -ForegroundColor Green
