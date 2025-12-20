import { useEffect, useMemo, useState } from "react";
import { NavLink, Route, Routes } from "react-router-dom";
import RoomsPage from "./pages/RoomsPage";
import DevicesPage from "./pages/DevicesPage";
import LogsPage from "./pages/LogsPage";
import SettingsPage from "./pages/SettingsPage";
import { apiCreateRoom, apiDeleteRoom, apiGetRooms, apiRenameRoom } from "./services/mockApi";
import type { Room } from "./types";
import { UiContext } from "./State";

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
    const ok = confirm('Delete room "' + current.name + '"?' );if (!ok) return;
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
            Selected: <b>{activeRoom?.name ?? "РІР‚вЂќ"}</b>{" "}
            <button onClick={refreshRooms} style={{ marginLeft: 6 }}>РІвЂ С”</button>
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
