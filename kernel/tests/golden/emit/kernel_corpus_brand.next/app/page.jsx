"use client";

import { useState } from "react";

export default function App() {
  const [proj, setProj] = useState([{key: "a", note: "2024 — ongoing", txt: "Archive"}, {key: "b", note: "Commissions and collaborations", txt: "Studio"}, {key: "c", note: "Everything else", txt: "Index"}]);

  return (
    <div style={{display: "flex", flexDirection: "column", gap: "var(--space-between-sections)", backgroundColor: "var(--paper-10)", maxWidth: "var(--measure-text)", padding: "var(--space-page)", marginInline: "auto"}}>
      <h1 style={{color: "var(--ink-100)", font: "var(--type-3)"}}>Studio</h1>
      <p style={{color: "var(--ink-70)", font: "var(--type-1)"}}>Design and software, made in one place.</p>
      <div>
        {proj.map((item) => (
          <div key={item.key}>
            <li style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-between-groups)", padding: "var(--space-within-group)"}}>
              <span style={{color: "var(--ink-100)", font: "var(--type-0)"}}>{item.txt.toUpperCase()}</span>
              <small style={{color: "var(--ink-50)", font: "var(--type-mono0)"}}>{item.note}</small>
            </li>
          </div>
        ))}
      </div>
      <small style={{color: "var(--ink-70)", font: "var(--type-mono0)"}}>hello@studio</small>
    </div>
  );
}
