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
    const ok = confirm('Delete device "' + d.name + '"? It will be removed from all rooms.' );if (!ok) return;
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