"use client";

import { useState } from "react";

export default function App() {
  const [wait, setWait] = useState([{key: "q0", name: "Alma"}, {key: "q1", name: "Bo"}]);
  const [seat, setSeat] = useState([{key: "q2", name: "Cyd"}]);

  function on_call() {
    const moving = wait.find((r) => r.key === "q0");
    const kept = wait.filter((r) => r.key !== "q0");
    setWait(kept);
    setSeat(moving === undefined ? seat : [...seat, moving]);
  }

  function on_back() {
    const moving = seat.find((r) => r.key === "q0");
    const kept = seat.filter((r) => r.key !== "q0");
    setSeat(kept);
    setWait(moving === undefined ? wait : [...wait, moving]);
  }

  return (
    <div style={{display: "flex", flexDirection: "column", gap: "var(--space-between-groups)"}}>
      <span>Queue</span>
      <div style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-within-group)"}}>
        <button type="button" onClick={on_call}>Seat</button>
        <button type="button" onClick={on_back}>Recall</button>
      </div>
      <div style={{display: "grid", gridTemplateColumns: "repeat(2,minmax(0,1fr))", gap: "var(--space-within-group)"}}>
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-micro)"}}>
          <span>Waiting</span>
          <div>
            {wait.map((item) => (
              <div key={item.key}>
                <span>{item.name}</span>
              </div>
            ))}
          </div>
        </div>
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-micro)"}}>
          <span>Seated</span>
          <div>
            {seat.map((item) => (
              <div key={item.key}>
                <span>{item.name}</span>
              </div>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
}
