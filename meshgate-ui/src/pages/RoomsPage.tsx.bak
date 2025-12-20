import { useContext, useEffect, useMemo, useState } from "react";
import type { Device, Room } from "../types";
import {
  apiGetDevices,
  apiGetRooms,
  apiResetMock,
  apiSetRoomTemporary,
  apiUpdateRoomMembers,
} from "../services/mockApi";
import { UiContext } from "../State";

function StatusDot({ s }: { s: Device["status"] }) {
  const cls =
    s === "online" ? "dot online" : s === "warning" ? "dot warning" : "dot offline";
  return <span className={cls} title={s} />;
}

export default function RoomsPage() {
  const { activeRoomId, setActiveRoomId } = useContext(UiContext);

  const [rooms, setRooms] = useState<Room[]>([]);
  const [devices, setDevices] = useState<Device[]>([]);
  const [filter, setFilter] = useState("");
  const [draftMembers, setDraftMembers] = useState<string[]>([]);
  const [temp, setTemp] = useState(false);

  useEffect(() => {
    (async () => {
      const [r, d] = await Promise.all([apiGetRooms(), apiGetDevices()]);
      setRooms(r);
      setDevices(d);

      if (r.length && !r.find((x) => x.id === activeRoomId)) {
        setActiveRoomId(r[0].id);
      }
    })();
  }, []);

  const activeRoom = useMemo(
    () => rooms.find((r) => r.id === activeRoomId) ?? rooms[0],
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
    return devices.filter((d) => d.name.toLowerCase().includes(q));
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
    setDraftMembers((prev) =>
      prev.includes(deviceId) ? prev.filter((x) => x !== deviceId) : [...prev, deviceId]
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
    if (r.length) setActiveRoomId(r[0].id);
  }

  function toggleAllInFilter() {
    const ids = filteredDevices.map((d) => d.id);
    const allSelected = ids.every((id) => draftMembers.includes(id));
    setDraftMembers((prev) => {
      const set = new Set(prev);
      if (allSelected) ids.forEach((id) => set.delete(id));
      else ids.forEach((id) => set.add(id));
      return Array.from(set);
    });
  }

  return (
    <div className="page">
      <div className="room-window">
        <div className="room-titlebar">
          <div className="room-title-left">
            <div className="room-title-text">{activeRoom?.name ?? "—"}</div>
            <div
              className={
                "room-status-chip " + (activeRoom?.status === "active" ? "chip-ok" : "chip-off")
              }
            >
              {activeRoom?.status ?? "—"}
            </div>
          </div>
          <div className="room-controls">
            <button className="room-control-btn" onClick={reset} title="Reset mock">
              ↺
            </button>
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

            <div className="btn btn-primary" onClick={apply}>
              Apply changes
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
                  {list.map((d) => {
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
              Это UI с мок-данными: Apply сохраняет состояние в localStorage и пишет лог.
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}

