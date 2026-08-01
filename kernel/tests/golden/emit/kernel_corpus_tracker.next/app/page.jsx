"use client";

import { useState } from "react";

export default function App() {
  const [habits, setHabits] = useState([]);
  const [draft, setDraft] = useState("");
  const [seq, setSeq] = useState(0);

  function on_add() {
    setHabits([...habits, {done: false, key: ("i" + String(seq)), txt: draft}]);
    setSeq(seq + 1);
    setDraft("");
  }

  function on_mark(item) {
    setHabits(habits.map((r) => (r.key === item.key ? {...r, done: !r.done} : r)));
  }

  function on_del(item) {
    setHabits(habits.filter((r) => r.key !== item.key));
  }

  return (
    <div style={{display: "flex", flexDirection: "column", gap: "var(--space-between-groups)", backgroundColor: "var(--paper-20)", padding: "var(--space-between-sections)"}}>
      <div style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-within-group)", backgroundColor: "var(--blue-70)", padding: "var(--space-group-pad)", borderRadius: "var(--radius-m)"}}>
        <span style={{color: "var(--paper-0)", font: "var(--type-3)"}}>Habits</span>
        <span style={{color: "var(--blue-20)", font: "var(--type-1)"}}>Today</span>
      </div>
      <input value={draft} placeholder={"Habit"} onChange={(e) => setDraft(e.target.value)} style={{backgroundColor: "var(--paper-0)", color: "var(--ink-100)", padding: "var(--space-within-group)", borderRadius: "var(--radius-s)"}} />
      <button type="button" onClick={on_add} style={{backgroundColor: "var(--green-60)", color: "var(--paper-0)", transitionDuration: "var(--motion-fast)", transitionTimingFunction: "var(--motion-ease)", padding: "var(--space-within-group)", borderRadius: "var(--radius-s)", font: "var(--type-1)"}}>Add</button>
      <div>
        {habits.map((item) => (
          <div key={item.key}>
            <div style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-inline)", backgroundColor: "var(--paper-0)", padding: "var(--space-within-group)", borderRadius: "var(--radius-s)"}}>
              <span style={{color: "var(--ink-100)", font: "var(--type-0)"}}>{item.txt}</span>
              <button type="button" onClick={() => on_mark(item)} style={{backgroundColor: "var(--amber-20)", color: "var(--amber-70)", padding: "var(--space-inline)", borderRadius: "var(--radius-full)"}}>{String(item.done)}</button>
              <button type="button" onClick={() => on_del(item)} style={{color: "var(--red-60)", padding: "var(--space-inline)", font: "var(--type-_1)"}}>Drop</button>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}
