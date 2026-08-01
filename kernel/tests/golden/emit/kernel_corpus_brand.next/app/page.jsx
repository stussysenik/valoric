"use client";

import { useState } from "react";

export default function App() {
  const [proj, setProj] = useState([{key: "a", note: "2024 — ongoing", txt: "Archive"}, {key: "b", note: "Commissions and collaborations", txt: "Studio"}, {key: "c", note: "Everything else", txt: "Index"}]);

  return (
    <div style={{display: "flex", flexDirection: "column", gap: "var(--space-between-sections)", backgroundColor: "var(--paper-10)", maxWidth: "var(--measure-text)", padding: "var(--space-page)", marginInline: "auto"}}>
      <span style={{color: "var(--ink-100)", font: "var(--type-3)"}}>Studio</span>
      <span style={{color: "var(--ink-70)", font: "var(--type-1)"}}>Design and software, made in one place.</span>
      <div>
        {proj.map((item) => (
          <div key={item.key}>
            <div style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-between-groups)", padding: "var(--space-within-group)"}}>
              <span style={{color: "var(--ink-100)", font: "var(--type-0)"}}>{item.txt.toUpperCase()}</span>
              <span style={{color: "var(--ink-50)", font: "var(--type-mono0)"}}>{item.note}</span>
            </div>
          </div>
        ))}
      </div>
      <span style={{color: "var(--ink-70)", font: "var(--type-mono0)"}}>hello@studio</span>
    </div>
  );
}
