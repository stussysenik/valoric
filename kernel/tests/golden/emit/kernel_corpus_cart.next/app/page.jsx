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
      <span>Cart</span>
      <div style={{display: "grid", gridTemplateColumns: "repeat(4,minmax(0,1fr))", gap: "var(--space-between-groups)"}}>
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-micro)"}}>
          <span>Unit</span>
          <span>{String(unit)}</span>
        </div>
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-micro)"}}>
          <span>Qty</span>
          <input value={typed} placeholder={"Qty"} onChange={(e) => setTyped(e.target.value)} />
        </div>
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-micro)"}}>
          <span>Line</span>
          <span>{String(line)}</span>
        </div>
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-micro)"}}>
          <span>Due</span>
          <span>{String(due)}</span>
        </div>
      </div>
      <div style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-micro)"}}>
        <span>To free ship</span>
        <span>{String(left)}</span>
      </div>
      <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)"}}>
        <div>
          {opts.map((item) => (
            <div key={item.key}>
              <div style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-micro)"}}>
                <span>{item.name}</span>
                <span>{String(item.on)}</span>
              </div>
            </div>
          ))}
        </div>
        <button type="button" onClick={on_gift}>Gift</button>
        <button type="button" onClick={on_note}>Receipt</button>
      </div>
    </div>
  );
}
