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
  const id = (globalThis.crypto?.randomUUID?.() ?? String(Math.random())).toString();
  s.logs.unshift({ id, ts: nowIso(), level, message });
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

  // удалить устройство из всех комнат
  s.rooms.forEach(r => {
    r.memberDeviceIds = r.memberDeviceIds.filter(id => id !== deviceId);
    r.status = r.memberDeviceIds.length > 0 ? "active" : "inactive";
  });

  s.devices = s.devices.filter(d => d.id !== deviceId);
  pushLog(s, "warn", `Device deleted: ${dev.name}.`);
  saveState(s);
}
