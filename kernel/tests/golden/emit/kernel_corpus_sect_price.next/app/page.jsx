"use client";

import { useState } from "react";

export default function App() {
  const [plans, setPlans] = useState([{key: "a", rate: "9", tier: "Solo"}, {key: "b", rate: "29", tier: "Studio"}, {key: "c", rate: "99", tier: "House"}]);

  return (
    <div style={{display: "flex", flexDirection: "column", gap: "var(--space-between-sections)", backgroundColor: "var(--paper-0)", maxWidth: "var(--measure-wide)", padding: "var(--space-page)", marginInline: "auto"}}>
      <span style={{color: "var(--ink-100)", font: "var(--type-3)"}}>Plans</span>
      <div>
        {plans.map((item) => (
          <div key={item.key}>
            <div style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-between-groups)", padding: "var(--space-within-group)"}}>
              <span style={{color: "var(--ink-100)", font: "var(--type-1)"}}>{item.tier}</span>
              <span style={{color: "var(--ink-70)", font: "var(--type-mono0)"}}>{item.rate}</span>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}
