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
