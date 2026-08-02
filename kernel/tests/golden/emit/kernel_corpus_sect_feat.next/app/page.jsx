"use client";

import { useState } from "react";

export default function App() {
  const [parts, setParts] = useState([{key: "a", name: "Draw", note: "Shapes, text and frames on one canvas"}, {key: "b", name: "Bind", note: "Values follow the data they came from"}, {key: "c", name: "Ship", note: "One document, every target"}]);

  return (
    <div style={{display: "flex", flexDirection: "column", gap: "var(--space-between-sections)", backgroundColor: "var(--paper-10)", maxWidth: "var(--measure-wide)", padding: "var(--space-page)", marginInline: "auto"}}>
      <h2 style={{color: "var(--ink-100)", font: "var(--type-3)"}}>What it does</h2>
      <div>
        {parts.map((item) => (
          <div key={item.key}>
            <li style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)", padding: "var(--space-within-group)"}}>
              <span style={{color: "var(--ink-100)", font: "var(--type-1)"}}>{item.name}</span>
              <small style={{color: "var(--ink-70)", font: "var(--type-0)"}}>{item.note}</small>
            </li>
          </div>
        ))}
      </div>
    </div>
  );
}
