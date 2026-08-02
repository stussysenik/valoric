"use client";

import { useState } from "react";

export default function App() {
  const [amount, setAmount] = useState(12000);
  const [heads, setHeads] = useState(5);
  const [party, setParty] = useState([{key: "p0", name: "Alma"}, {key: "p1", name: "Bo"}, {key: "p2", name: "Cyd"}]);
  const share = (heads === 0 ? 0 : Math.trunc(amount / heads));
  const odd = (heads === 0 ? 0 : amount % heads);

  function on_p1() {
    setAmount(1000);
  }

  function on_p2() {
    setAmount(2000);
  }

  function on_p3() {
    setAmount(5000);
  }

  function on_p4() {
    setAmount(10000);
  }

  function on_p5() {
    setAmount(20000);
  }

  function on_p6() {
    setAmount(50000);
  }

  function on_more() {
    setHeads(heads + 1);
  }

  function on_few() {
    setHeads(2);
  }

  return (
    <div style={{display: "flex", flexDirection: "column", gap: "var(--space-between-sections)"}}>
      <h1>Split</h1>
      <div style={{display: "grid", gridTemplateColumns: "repeat(6,minmax(0,1fr))", gap: "var(--space-group-pad)"}}>
        <button type="button" onClick={on_p1}>10</button>
        <button type="button" onClick={on_p2}>20</button>
        <button type="button" onClick={on_p3}>50</button>
        <button type="button" onClick={on_p4}>100</button>
        <button type="button" onClick={on_p5}>200</button>
        <button type="button" onClick={on_p6}>500</button>
      </div>
      <div style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-micro)"}}>
        <small>Total</small>
        <data>{String(amount)}</data>
      </div>
      <div style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-micro)"}}>
        <small>Heads</small>
        <data>{String(heads)}</data>
        <button type="button" onClick={on_more}>Add</button>
        <button type="button" onClick={on_few}>Reset</button>
      </div>
      <div style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-micro)"}}>
        <small>Share</small>
        <data>{String(share)}</data>
      </div>
      <div style={{display: "flex", flexDirection: "row", flexWrap: "wrap", gap: "var(--space-micro)"}}>
        <small>Odd</small>
        <data>{String(odd)}</data>
      </div>
      <div>
        {party.map((item) => (
          <div key={item.key}>
            <li>{item.name}</li>
          </div>
        ))}
      </div>
    </div>
  );
}
