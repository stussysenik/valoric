"use client";

import { useState } from "react";

export default function App() {
  const [open, setOpen] = useState([{key: "b0", name: "Draft the specials board"}, {key: "b1", name: "Photograph the new arrivals"}]);
  const [done, setDone] = useState([{key: "b2", name: "Renew the street permit"}]);
  const [draft, setDraft] = useState("");
  const [seq, setSeq] = useState(0);

  function on_add() {
    setOpen([...open, {key: ("i" + String(seq)), name: draft}]);
    setSeq(seq + 1);
    setDraft("");
  }

  function on_odrop(item) {
    setOpen(open.filter((r) => r.key !== item.key));
  }

  return (
    <div style={{display: "flex", flexDirection: "column", gap: "var(--space-between-groups)"}}>
      <span>Board</span>
      <input value={draft} placeholder={"Card"} onChange={(e) => setDraft(e.target.value)} />
      <button type="button" onClick={on_add}>Add</button>
      <div style={{display: "grid", gridTemplateColumns: "repeat(2,minmax(0,1fr))", gap: "var(--space-within-group)"}}>
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-micro)"}}>
          <span>Open</span>
          <div>
            {open.map((item) => (
              <div key={item.key}>
                <div style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-micro)"}}>
                  <span>{item.name}</span>
                  <button type="button" onClick={() => on_odrop(item)}>Drop</button>
                </div>
              </div>
            ))}
          </div>
        </div>
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-micro)"}}>
          <span>Done</span>
          <div>
            {done.map((item) => (
              <div key={item.key}>
                <div style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-micro)"}}>
                  <span>{item.name}</span>
                </div>
              </div>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
}
