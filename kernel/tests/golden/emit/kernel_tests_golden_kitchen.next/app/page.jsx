"use client";

import { useState } from "react";

export default function App() {
  const [s, setS] = useState("hi");
  const [n, setN] = useState(7);
  const [b, setB] = useState(true);

  function on_put() {
    setS("x");
  }

  function on_tog() {
    setB(!b);
  }

  function on_inc() {
    setN(n + 1);
  }

  return (
    <div style={{display: "flex", flexDirection: "column", gap: "var(--space-between-sections)"}}>
      <span>{s}</span>
      <span>{String(n)}</span>
      <button type="button" onClick={on_put}>{s.toUpperCase()}</button>
      <button type="button" onClick={on_tog}>T</button>
      <button type="button" onClick={on_inc}>+</button>
      <span>{String(b)}</span>
      <input value={s} placeholder={"type"} onChange={(e) => setS(e.target.value)} />
      <div style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-micro)"}}>
        <span>deep</span>
      </div>
    </div>
  );
}
