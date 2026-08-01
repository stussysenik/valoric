"use client";

import { useState } from "react";

export default function App() {
  const [todos, setTodos] = useState([]);
  const [draft, setDraft] = useState("");
  const [seq, setSeq] = useState(0);

  function on_add() {
    setTodos([...todos, {done: false, key: ("i" + String(seq)), txt: draft}]);
    setSeq(seq + 1);
    setDraft("");
  }

  function on_mark(item) {
    setTodos(todos.map((r) => (r.key === item.key ? {...r, done: !r.done} : r)));
  }

  function on_del(item) {
    setTodos(todos.filter((r) => r.key !== item.key));
  }

  return (
    <div style={{display: "flex", flexDirection: "column", gap: "var(--space-between-groups)"}}>
      <input value={draft} placeholder={"Task"} onChange={(e) => setDraft(e.target.value)} />
      <button type="button" onClick={on_add}>Add</button>
      <div>
        {todos.map((item) => (
          <div key={item.key}>
            <div style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-micro)"}}>
              <span>{item.txt}</span>
              <button type="button" onClick={() => on_mark(item)}>{String(item.done)}</button>
              <button type="button" onClick={() => on_del(item)}>Drop</button>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}
