"use client";

import { useState } from "react";

export default function App() {
  const [bill, setBill] = useState("0");
  const [rate, setRate] = useState(15);
  const tip = Math.trunc(((/^-?[0-9]+$/.test(bill) ? parseInt(bill, 10) : 0) * rate) / 100);
  const label = (String(tip) + " (15%)");

  return (
    <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)"}}>
      <span>{label}</span>
      <span>{String(tip)}</span>
      <input value={bill} placeholder={"bill"} onChange={(e) => setBill(e.target.value)} />
    </div>
  );
}
