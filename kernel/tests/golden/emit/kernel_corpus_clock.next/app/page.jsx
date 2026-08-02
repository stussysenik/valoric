"use client";

import { useState } from "react";

export default function App() {
  const [count, setCount] = useState(0);
  const [t, setT] = useState(114);

  function on_inc() {
    setCount(count + 1);
  }

  return (
    <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)"}}>
      <data>{String(t)}</data>
      <button type="button" onClick={on_inc}>+1</button>
    </div>
  );
}
