"use client";

import { useState } from "react";

export default function App() {
  const [works, setWorks] = useState([{key: "a", note: "Colour study, three fields", txt: "Blue Red and Purple"}, {key: "b", note: "Editorial layout for a printed run", txt: "Long Format"}, {key: "c", note: "Identity and motion for a record label", txt: "Signal"}]);

  return (
    <div style={{display: "flex", flexDirection: "column", gap: "var(--space-between-sections)", backgroundColor: "var(--paper-0)", maxWidth: "var(--measure-wide)", padding: "var(--space-page)", marginInline: "auto"}}>
      <h1 style={{color: "var(--ink-100)", font: "var(--type-4)"}}>Blue Red and Purple</h1>
      <p style={{color: "var(--ink-70)", font: "var(--type-1)"}}>A field of colour, three at a time.</p>
      <div style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-between-groups)"}}>
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)", backgroundColor: "var(--blue-70)", padding: "var(--space-between-sections)", borderRadius: "var(--radius-m)"}}>
          <h2 style={{color: "var(--paper-0)", font: "var(--type-3)"}}>Blue</h2>
          <small style={{color: "var(--paper-0)", font: "var(--type-_1)"}}>First field</small>
        </div>
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)", backgroundColor: "var(--red-60)", padding: "var(--space-between-sections)", borderRadius: "var(--radius-m)"}}>
          <h2 style={{color: "var(--paper-0)", font: "var(--type-3)"}}>Red</h2>
          <small style={{color: "var(--paper-0)", font: "var(--type-_1)"}}>Second field</small>
        </div>
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)", backgroundColor: "var(--blue-80)", padding: "var(--space-between-sections)", borderRadius: "var(--radius-m)"}}>
          <h2 style={{color: "var(--paper-0)", font: "var(--type-3)"}}>Purple</h2>
          <small style={{color: "var(--paper-0)", font: "var(--type-_1)"}}>Third field</small>
        </div>
      </div>
      <h2 style={{color: "var(--ink-100)", font: "var(--type-2)"}}>Works</h2>
      <div>
        {works.map((item) => (
          <div key={item.key}>
            <li style={{display: "flex", flexDirection: "column", gap: "var(--space-micro)", backgroundColor: "var(--paper-20)", padding: "var(--space-group-pad)", borderRadius: "var(--radius-m)"}}>
              <span style={{color: "var(--ink-100)", font: "var(--type-2)"}}>{item.txt}</span>
              <small style={{color: "var(--ink-70)", font: "var(--type-0)"}}>{item.note}</small>
            </li>
          </div>
        ))}
      </div>
      <small style={{color: "var(--ink-50)", font: "var(--type-_1)"}}>Built in Valoric</small>
    </div>
  );
}
