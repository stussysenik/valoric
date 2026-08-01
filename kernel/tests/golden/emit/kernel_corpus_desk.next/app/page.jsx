"use client";

import { useState } from "react";

export default function App() {
  const [rows, setRows] = useState([{at: "09:00", key: "d0", state: "open", who: "Alma"}, {at: "10:30", key: "d1", state: "hold", who: "Bo"}, {at: "13:15", key: "d2", state: "open", who: "Cyd"}]);

  function on_hold(item) {
    setRows(rows.map((r) => (r.key === item.key ? {...r, state: "hold"} : r)));
  }

  function on_done(item) {
    setRows(rows.map((r) => (r.key === item.key ? {...r, state: "done"} : r)));
  }

  return (
    <div style={{display: "flex", flexDirection: "column", gap: "var(--space-between-groups)"}}>
      <span>Desk</span>
      <div>
        {rows.map((item) => (
          <div key={item.key}>
            <div style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-micro)"}}>
              <span>{item.who}</span>
              <span>{item.at}</span>
              <span>{item.state.toUpperCase()}</span>
              <button type="button" onClick={() => on_hold(item)}>Hold</button>
              <button type="button" onClick={() => on_done(item)}>Done</button>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}
