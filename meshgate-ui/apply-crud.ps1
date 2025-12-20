$ErrorActionPreference = "Stop"
$Root = $PSScriptRoot
Set-Location $Root

function Fail($msg) {
  Write-Host "ERROR: $msg" -ForegroundColor Red
  exit 1
}

function Ok($msg) {
  Write-Host "OK: $msg" -ForegroundColor Green
}

function Info($msg) {
  Write-Host "INFO: $msg" -ForegroundColor Cyan
}

function Write-Utf8NoBom([string]$path, [string]$content) {
  $enc = New-Object System.Text.UTF8Encoding($false)
  $full = (Resolve-Path (Split-Path $path -Parent)).Path
  if (-not (Test-Path $full)) { New-Item -ItemType Directory -Force -Path $full | Out-Null }
  [System.IO.File]::WriteAllText((Resolve-Path $path), $content, $enc)
}

function Write-Utf8NoBomCreate([string]$path, [string]$content) {
  $enc = New-Object System.Text.UTF8Encoding($false)

  $fullPath = if ([System.IO.Path]::IsPathRooted($path)) { $path } else { Join-Path $Root $path }
  $dir = Split-Path $fullPath -Parent
  if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }

  [System.IO.File]::WriteAllText($fullPath, $content, $enc)
}

function Assert-Contains([string]$path, [string]$pattern, [string]$hint) {
  if (-not (Test-Path $path)) { Fail "Missing file: $path ($hint)" }
  $found = Select-String -Path $path -Pattern $pattern -Quiet
  if (-not $found) { Fail "Check failed: '$pattern' not found in $path ($hint)" }
  Ok "$hint"
}

# --- preflight ---
if (-not (Test-Path (Join-Path $Root "package.json"))) { Fail "Run this script from the project root (folder with package.json)." }


# --- deps ---
Info "Installing deps (react-router-dom) if needed..."
npm i react-router-dom | Out-Null
Ok "Dependencies ensured."

# --- ensure src/state.ts (clean) ---
$stateTs = @"
import { createContext } from "react";

export type UiState = {
  activeRoomId: string;
  setActiveRoomId: (id: string) => void;
};

export const UiContext = createContext<UiState>({
  activeRoomId: "wg-0",
  setActiveRoomId: () => {},
});
"@
Write-Utf8NoBomCreate ".\src\state.ts" $stateTs
Ok "state.ts written."

# --- App.tsx (overwrite with working dynamic sidebar + room CRUD buttons) ---
$appTsx = @"
import { useEffect, useMemo, useState } from "react";
import { NavLink, Route, Routes } from "react-router-dom";
import RoomsPage from "./pages/RoomsPage";
import DevicesPage from "./pages/DevicesPage";
import LogsPage from "./pages/LogsPage";
import SettingsPage from "./pages/SettingsPage";
import { apiCreateRoom, apiDeleteRoom, apiGetRooms, apiRenameRoom } from "./services/mockApi";
import type { Room } from "./types";
import { UiContext } from "./state";

export default function App() {
  const [rooms, setRooms] = useState<Room[]>([]);
  const [activeRoomId, setActiveRoomId] = useState<string>("wg-0");

  async function refreshRooms() {
    const r = await apiGetRooms();
    setRooms(r);
    if (r.length && !r.find(x => x.id === activeRoomId)) setActiveRoomId(r[0].id);
  }

  useEffect(() => {
    refreshRooms();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, []);

  const activeRoom = useMemo(() => rooms.find(r => r.id === activeRoomId), [rooms, activeRoomId]);

  async function createRoomUi() {
    const name = prompt("Room name?", "WG-new");
    if (!name) return;
    const r = await apiCreateRoom(name);
    await refreshRooms();
    setActiveRoomId(r.id);
  }

  async function renameRoomUi() {
    const current = rooms.find(r => r.id === activeRoomId);
    if (!current) return;
    const name = prompt("New room name?", current.name);
    if (!name) return;
    await apiRenameRoom(current.id, name);
    await refreshRooms();
  }

  async function deleteRoomUi() {
    const current = rooms.find(r => r.id === activeRoomId);
    if (!current) return;
    const ok = confirm(\`Delete room "\${current.name}"?\`);
    if (!ok) return;
    await apiDeleteRoom(current.id);
    await refreshRooms();
    const next = (await apiGetRooms())[0];
    if (next) setActiveRoomId(next.id);
  }

  return (
    <UiContext.Provider value={{ activeRoomId, setActiveRoomId }}>
      <div className="app">
        <aside className="sidebar">
          <div className="sidebar-title">Rooms</div>

          {rooms.map(r => (
            <div
              key={r.id}
              className={"nest-card " + (r.id === activeRoomId ? "active-room" : "")}
              onClick={() => setActiveRoomId(r.id)}
              role="button"
              tabIndex={0}
            >
              <div className="nest-header-row">
                <div className="nest-name">{r.name}</div>
                <div className={"nest-chip " + (r.status === "active" ? "active" : "inactive")}>
                  {r.status === "active" ? "Active" : "Inactive"}
                </div>
              </div>
              <div className="nest-footer-row">
                <span>Devices: {r.memberDeviceIds.length}</span>
                <span>Type: Mixed</span>
              </div>
            </div>
          ))}

          <div className="sidebar-hint">
            Selected: <b>{activeRoom?.name ?? "—"}</b>{" "}
            <button onClick={refreshRooms} style={{ marginLeft: 6 }}>↺</button>
            <div style={{ marginTop: 8, display: "flex", gap: 6, flexWrap: "wrap" }}>
              <button onClick={createRoomUi}>+ Room</button>
              <button onClick={renameRoomUi}>Rename</button>
              <button onClick={deleteRoomUi}>Delete</button>
            </div>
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
    </UiContext.Provider>
  );
}
"@
Write-Utf8NoBomCreate ".\src\App.tsx" $appTsx
Ok "App.tsx written."

# --- DevicesPage.tsx (overwrite with CRUD using prompt/confirm) ---
$devicesPage = @"
import { useEffect, useState } from "react";
import type { Device } from "../types";
import { apiCreateDevice, apiDeleteDevice, apiGetDevices, apiUpdateDevice } from "../services/mockApi";

export default function DevicesPage() {
  const [devices, setDevices] = useState<Device[]>([]);

  async function refresh() {
    setDevices(await apiGetDevices());
  }

  useEffect(() => {
    refresh();
  }, []);

  async function addDevice() {
    const name = prompt("Device name?", "New-device");
    if (!name) return;

    const group = (prompt("Group? PC / PR / Other", "PC") ?? "PC") as Device["group"];
    const os = (prompt("OS? Windows / Linux / macOS / Unknown", "Unknown") ?? "Unknown") as Device["os"];

    await apiCreateDevice({ name, group, os, status: "offline" });
    await refresh();
  }

  async function editDevice(d: Device) {
    const name = prompt("Device name?", d.name);
    if (!name) return;

    const group = (prompt("Group? PC / PR / Other", d.group) ?? d.group) as Device["group"];
    const os = (prompt("OS? Windows / Linux / macOS / Unknown", d.os) ?? d.os) as Device["os"];
    const status = (prompt("Status? online / offline / warning", d.status) ?? d.status) as Device["status"];

    await apiUpdateDevice(d.id, { name, group, os, status });
    await refresh();
  }

  async function delDevice(d: Device) {
    const ok = confirm(\`Delete device "\${d.name}"? It will be removed from all rooms.\`);
    if (!ok) return;
    await apiDeleteDevice(d.id);
    await refresh();
  }

  return (
    <div className="page">
      <div style={{ display: "flex", justifyContent: "space-between", alignItems: "center" }}>
        <h2 style={{ marginTop: 0 }}>Devices</h2>
        <div style={{ display: "flex", gap: 8 }}>
          <button onClick={refresh}>Refresh</button>
          <button onClick={addDevice}>+ Add device</button>
        </div>
      </div>

      <div className="devices-list">
        {devices.map((d) => (
          <div key={d.id} className="device-row" style={{ justifyContent: "space-between" }}>
            <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
              <span className={"dot " + d.status} />
              <span style={{ width: 140, fontWeight: "bold" }}>{d.name}</span>
              <span style={{ width: 90 }}>{d.group}</span>
              <span style={{ width: 110 }}>{d.os}</span>
              <span style={{ opacity: 0.8 }}>{d.status}</span>
            </div>

            <div style={{ display: "flex", gap: 8 }}>
              <button onClick={() => editDevice(d)}>Edit</button>
              <button onClick={() => delDevice(d)}>Delete</button>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}
"@
Write-Utf8NoBomCreate ".\src\pages\DevicesPage.tsx" $devicesPage
Ok "DevicesPage.tsx written."

# --- mockApi.ts (append CRUD if missing) ---
$mockPath = ".\src\services\mockApi.ts"
if (-not (Test-Path $mockPath)) { Fail "Missing $mockPath" }

$mock = [System.IO.File]::ReadAllText((Resolve-Path $mockPath))
if ($mock -notmatch "apiCreateRoom" -and $mock -notmatch "apiCreateDevice") {
  Info "Appending CRUD functions to mockApi.ts..."
  $append = @"

function genId(prefix: string) {
  const id = (globalThis.crypto?.randomUUID?.() ?? String(Math.random()).slice(2)).toString();
  return `${prefix}-${id}`;
}

export async function apiCreateRoom(name: string): Promise<Room> {
  const s = loadState();
  const room: Room = {
    id: genId("wg"),
    name,
    status: "inactive",
    temporary: false,
    memberDeviceIds: [],
  };
  s.rooms.push(room);
  pushLog(s, "info", `Room created: ${room.name}.`);
  saveState(s);
  return room;
}

export async function apiRenameRoom(roomId: string, newName: string): Promise<Room> {
  const s = loadState();
  const room = s.rooms.find(r => r.id === roomId);
  if (!room) throw new Error("Room not found");
  const old = room.name;
  room.name = newName;
  pushLog(s, "info", `Room renamed: ${old} -> ${newName}.`);
  saveState(s);
  return room;
}

export async function apiDeleteRoom(roomId: string): Promise<void> {
  const s = loadState();
  const room = s.rooms.find(r => r.id === roomId);
  if (!room) throw new Error("Room not found");
  s.rooms = s.rooms.filter(r => r.id !== roomId);
  pushLog(s, "warn", `Room deleted: ${room.name}.`);
  saveState(s);
}

export async function apiCreateDevice(d: Omit<Device, "id">): Promise<Device> {
  const s = loadState();
  const device: Device = { ...d, id: genId("dev") };
  s.devices.push(device);
  pushLog(s, "info", `Device created: ${device.name}.`);
  saveState(s);
  return device;
}

export async function apiUpdateDevice(deviceId: string, patch: Partial<Omit<Device, "id">>): Promise<Device> {
  const s = loadState();
  const dev = s.devices.find(x => x.id === deviceId);
  if (!dev) throw new Error("Device not found");
  Object.assign(dev, patch);
  pushLog(s, "info", `Device updated: ${dev.name}.`);
  saveState(s);
  return dev;
}

export async function apiDeleteDevice(deviceId: string): Promise<void> {
  const s = loadState();
  const dev = s.devices.find(x => x.id === deviceId);
  if (!dev) throw new Error("Device not found");

  s.rooms.forEach(r => {
    r.memberDeviceIds = r.memberDeviceIds.filter(id => id !== deviceId);
    r.status = r.memberDeviceIds.length > 0 ? "active" : "inactive";
  });

  s.devices = s.devices.filter(d => d.id !== deviceId);
  pushLog(s, "warn", `Device deleted: ${dev.name}.`);
  saveState(s);
}
"@
  $mock2 = $mock + $append
  $enc = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText((Resolve-Path $mockPath), $mock2, $enc)
  Ok "mockApi.ts updated."
} else {
  Ok "mockApi.ts already contains CRUD (skipped append)."
}

# --- sanity checks ---
Assert-Contains ".\src\App.tsx" "UiContext\.Provider" "App uses UiContext.Provider"
Assert-Contains ".\src\App.tsx" "apiCreateRoom" "App imports room CRUD"
Assert-Contains ".\src\pages\DevicesPage.tsx" "apiCreateDevice" "Devices page uses device CRUD"
Assert-Contains ".\src\services\mockApi.ts" "apiCreateRoom" "mockApi has apiCreateRoom"
Assert-Contains ".\src\services\mockApi.ts" "apiCreateDevice" "mockApi has apiCreateDevice"

# --- build check ---
Info "Running production build to verify..."
npm run build
if ($LASTEXITCODE -ne 0) { Fail "npm run build failed. Fix errors above." }
Ok "Build succeeded."

Info "Done. Start dev server with: npm run dev"
