"use client";

import { useState } from "react";

export default function App() {
  const [at, setAt] = useState("list");
  const [draft, setDraft] = useState("");
  const [seq, setSeq] = useState(1);
  const [items, setItems] = useState([{key: "i0", name: "Ink", qty: 4}]);
  const n = items.length;

  function on_go() {
    setAt("add");
  }

  function on_put() {
    setItems([...items, {key: ("i" + String(seq)), name: draft, qty: 0}]);
    setSeq(seq + 1);
    setDraft("");
  }

  function on_back() {
    setAt("list");
  }

  return (
    <div>
      {at === "list" && (
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)"}}>
          <span>Stock</span>
          <span>{String(n)}</span>
          <div>
            {items.map((item) => (
              <div key={item.key}>
                <div style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-micro)"}}>
                  <span>{item.name}</span>
                  <span>{String(item.qty)}</span>
                </div>
              </div>
            ))}
          </div>
          <button type="button" onClick={on_go}>Add</button>
        </div>
      )}
      {at === "add" && (
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)"}}>
          <input value={draft} placeholder={"Item"} onChange={(e) => setDraft(e.target.value)} />
          <button type="button" onClick={on_put}>Save</button>
          <button type="button" onClick={on_back}>Stock</button>
        </div>
      )}
    </div>
  );
}
