"use client";

import { useState } from "react";

export default function App() {
  const [at, setAt] = useState("file");
  const [items, setItems] = useState([{key: "f1", label: "File"}, {key: "e1", label: "Edit"}, {key: "v1", label: "View"}]);

  function on_gofile() {
    setAt("file");
  }

  function on_goedit() {
    setAt("edit");
  }

  function on_goview() {
    setAt("view");
  }

  return (
    <div style={{display: "flex", flexDirection: "column", gap: "var(--space-micro)"}}>
      <h1>Menu</h1>
      <nav style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-within-group)"}}>
        <button type="button" onClick={on_gofile}>File</button>
        <button type="button" onClick={on_goedit}>Edit</button>
        <button type="button" onClick={on_goview}>View</button>
      </nav>
      <div>
        {items.map((item) => (
          <div key={item.key}>
            <li>{item.label.toUpperCase()}</li>
          </div>
        ))}
      </div>
      <div>
        {at === "file" && (
          <div style={{display: "flex", flexDirection: "column", gap: "var(--space-micro)"}}>
            <h2>File</h2>
          </div>
        )}
        {at === "edit" && (
          <div style={{display: "flex", flexDirection: "column", gap: "var(--space-micro)"}}>
            <h2>Edit</h2>
          </div>
        )}
        {at === "view" && (
          <div style={{display: "flex", flexDirection: "column", gap: "var(--space-micro)"}}>
            <h2>View</h2>
          </div>
        )}
      </div>
    </div>
  );
}
