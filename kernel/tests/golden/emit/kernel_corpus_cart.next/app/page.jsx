"use client";

import { useState } from "react";

export default function App() {
  const [unit, setUnit] = useState(350);
  const [typed, setTyped] = useState("2");
  const [opts, setOpts] = useState([{key: "gift", name: "Gift wrap", on: false}, {key: "note", name: "Receipt", on: true}]);
  const n = (/^-?[0-9]+$/.test(typed) ? parseInt(typed, 10) : 0);
  const line = (n * unit);
  const left = (5000 - line);
  const due = (line + 500);

  function on_gift() {
    setOpts(opts.map((r) => (r.key === "gift" ? {...r, on: !r.on} : r)));
  }

  function on_note() {
    setOpts(opts.map((r) => (r.key === "note" ? {...r, on: !r.on} : r)));
  }

  return (
    <div style={{display: "flex", flexDirection: "column", gap: "var(--space-page)"}}>
      <h1>Cart</h1>
      <div style={{display: "grid", gridTemplateColumns: "repeat(4,minmax(0,1fr))", gap: "var(--space-between-groups)"}}>
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-micro)"}}>
          <small>Unit</small>
          <data>{String(unit)}</data>
        </div>
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-micro)"}}>
          <small>Qty</small>
          <input value={typed} placeholder={"Qty"} onChange={(e) => setTyped(e.target.value)} />
        </div>
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-micro)"}}>
          <small>Line</small>
          <data>{String(line)}</data>
        </div>
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-micro)"}}>
          <small>Due</small>
          <data>{String(due)}</data>
        </div>
      </div>
      <div style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-micro)"}}>
        <small>To free ship</small>
        <data>{String(left)}</data>
      </div>
      <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)"}}>
        <div>
          {opts.map((item) => (
            <div key={item.key}>
              <li style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-micro)"}}>
                <span>{item.name}</span>
                <data>{String(item.on)}</data>
              </li>
            </div>
          ))}
        </div>
        <button type="button" onClick={on_gift}>Gift</button>
        <button type="button" onClick={on_note}>Receipt</button>
      </div>
    </div>
  );
}
