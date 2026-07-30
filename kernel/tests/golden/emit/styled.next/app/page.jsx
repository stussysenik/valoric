"use client";

import { useState } from "react";

export default function App() {
  const [count, setCount] = useState(0);

  function on_inc() {
    setCount(count + 1);
  }

  return (
    <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)", backgroundColor: "var(--semantic-surface-desk)", padding: "var(--space-group-pad)", borderRadius: "var(--radius-s)"}}>
      <span style={{color: "var(--semantic-text-primary)", font: "var(--type-0)"}}>{String(count)}</span>
      <button type="button" onClick={on_inc} style={{backgroundColor: "var(--semantic-grammar-soft)", transitionDuration: "var(--motion-fast)", transitionTimingFunction: "var(--motion-ease)", font: "var(--type-1)"}}>+1</button>
    </div>
  );
}
