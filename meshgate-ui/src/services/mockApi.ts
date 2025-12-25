import type { Device, LogEvent, Room } from "../types";

const LS_KEY = "meshgate_mock_state_v1";
const API_BASE = (import.meta as any).env?.VITE_API_BASE_URL as string | undefined;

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
  const id = (globalThis.crypto?.randomUUID?.() ?? String(Math.random())).toString();
  s.logs.unshift({ id, ts: nowIso(), level, message });
}

function genId(prefix: string) {
  const id = (globalThis.crypto?.randomUUID?.() ?? String(Math.random()).slice(2)).toString();
  return `${prefix}-${id}`;
}

async function http<T>(path: string, init?: RequestInit): Promise<T> {
  const res = await fetch(`${API_BASE}${path}`, {
    ...init,
    headers: {
      "Content-Type": "application/json",
      ...(init?.headers || {}),
    },
  });
  if (!res.ok) {
    const txt = await res.text().catch(() => "");
    throw new Error(`${res.status} ${res.statusText} ${txt}`);
  }
  // 204 etc.
  if (res.status === 204) return undefined as unknown as T;
  return (await res.json()) as T;
}

/** ROOMS **/
export async function apiGetRooms(): Promise<Room[]> {
  if (API_BASE) return http<Room[]>("/api/rooms");
  return loadState().rooms;
}

export async function apiCreateRoom(name: string): Promise<Room> {
  if (API_BASE) return http<Room>("/api/rooms", { method: "POST", body: JSON.stringify({ name }) });

  const s = loadState();
  const r: Room = { id: genId("wg"), name, status: "inactive", temporary: false, memberDeviceIds: [] };
  s.rooms.push(r);
  pushLog(s, "info", `Room created: ${name}`);
  saveState(s);
  return r;
}

export async function apiRenameRoom(roomId: string, name: string): Promise<Room> {
  if (API_BASE) return http<Room>(`/api/rooms/${encodeURIComponent(roomId)}/rename`, { method: "PATCH", body: JSON.stringify({ name }) });

  const s = loadState();
  const room = s.rooms.find(r => r.id === roomId);
  if (!room) throw new Error("Room not found");
  room.name = name;
  pushLog(s, "info", `Room renamed: ${roomId} -> ${name}`);
  saveState(s);
  return room;
}

export async function apiDeleteRoom(roomId: string): Promise<void> {
  if (API_BASE) {
    await http<{ ok: boolean }>(`/api/rooms/${encodeURIComponent(roomId)}`, { method: "DELETE" });
    return;
  }

  const s = loadState();
  s.rooms = s.rooms.filter(r => r.id !== roomId);
  pushLog(s, "warn", `Room deleted: ${roomId}`);
  saveState(s);
}

export async function apiUpdateRoomMembers(roomId: string, memberDeviceIds: string[]): Promise<Room> {
  if (API_BASE) return http<Room>(`/api/rooms/${encodeURIComponent(roomId)}/members`, { method: "PATCH", body: JSON.stringify({ memberDeviceIds }) });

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
  if (API_BASE) return http<Room>(`/api/rooms/${encodeURIComponent(roomId)}/temporary`, { method: "PATCH", body: JSON.stringify({ temporary }) });

  const s = loadState();
  const room = s.rooms.find(r => r.id === roomId);
  if (!room) throw new Error("Room not found");

  room.temporary = temporary;
  pushLog(s, "info", `Room ${room.name}: temporary = ${temporary}.`);
  saveState(s);
  return room;
}

/** DEVICES **/
export async function apiGetDevices(): Promise<Device[]> {
  if (API_BASE) return http<Device[]>("/api/devices");
  return loadState().devices;
}

export async function apiCreateDevice(d: Omit<Device, "id">): Promise<Device> {
  if (API_BASE) return http<Device>("/api/devices", { method: "POST", body: JSON.stringify(d) });

  const s = loadState();
  const created: Device = { id: genId("dev"), ...d };
  s.devices.push(created);
  pushLog(s, "info", `Device created: ${created.name}`);
  saveState(s);
  return created;
}

export async function apiUpdateDevice(id: string, patch: Partial<Omit<Device, "id">>): Promise<Device> {
  if (API_BASE) return http<Device>(`/api/devices/${encodeURIComponent(id)}`, { method: "PATCH", body: JSON.stringify(patch) });

  const s = loadState();
  const d = s.devices.find(x => x.id === id);
  if (!d) throw new Error("Device not found");
  Object.assign(d, patch);
  pushLog(s, "info", `Device updated: ${d.name}`);
  saveState(s);
  return d;
}

export async function apiDeleteDevice(id: string): Promise<void> {
  if (API_BASE) {
    await http<{ ok: boolean }>(`/api/devices/${encodeURIComponent(id)}`, { method: "DELETE" });
    return;
  }

  const s = loadState();
  s.devices = s.devices.filter(x => x.id !== id);
  // also remove from rooms
  for (const r of s.rooms) r.memberDeviceIds = r.memberDeviceIds.filter(mid => mid !== id);
  pushLog(s, "warn", `Device deleted: ${id}`);
  saveState(s);
}

/** LOGS **/
export async function apiGetLogs(): Promise<LogEvent[]> {
  // пока логи только моковые
  return loadState().logs;
}

export async function apiResetMock(): Promise<void> {
  saveState(seed());
}
