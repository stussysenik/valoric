"use client";

import { useState } from "react";

export default function App() {
  const [days, setDays] = useState([{day: "Monday", key: "a", span: "11 – 19"}, {day: "Tuesday", key: "b", span: "11 – 19"}, {day: "Wednesday", key: "c", span: "11 – 19"}, {day: "Thursday", key: "d", span: "11 – 19"}, {day: "Friday", key: "e", span: "11 – 21"}, {day: "Saturday", key: "f", span: "10 – 21"}, {day: "Sunday", key: "g", span: "Closed"}]);

  return (
    <div style={{display: "flex", flexDirection: "column", gap: "var(--space-between-sections)", backgroundColor: "var(--paper-0)", maxWidth: "var(--measure-wide)", padding: "var(--space-page)", marginInline: "auto"}}>
      <span style={{color: "var(--ink-100)", font: "var(--type-3)"}}>Hours</span>
      <div>
        {days.map((item) => (
          <div key={item.key}>
            <div style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-between-groups)", padding: "var(--space-within-group)"}}>
              <span style={{color: "var(--ink-100)", font: "var(--type-1)"}}>{item.day}</span>
              <span style={{color: "var(--ink-70)", font: "var(--type-mono0)"}}>{item.span}</span>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}
