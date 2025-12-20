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
        оги обновятся после Apply на вкладке Rooms.
      </div>
    </div>
  );
}
