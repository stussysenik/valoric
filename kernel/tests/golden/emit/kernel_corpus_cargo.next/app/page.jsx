"use client";

import { useState } from "react";

export default function App() {
  const [none, setNone] = useState(0);

  return (
    <div style={{display: "flex", flexDirection: "column", gap: "var(--space-between-sections)", backgroundColor: "var(--paper-10)", maxWidth: "var(--measure-text)", padding: "var(--space-page)", marginInline: "auto"}}>
      <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)", alignItems: "center", textAlign: "center"}}>
        <h1 style={{color: "var(--ink-100)", font: "var(--type-6)", fontFamily: "var(--type-serif)", fontWeight: "var(--weight-light)"}}>Studio Cargo</h1>
        <h2 style={{color: "var(--ink-70)", font: "var(--type-1)", letterSpacing: "var(--track-wide)"}}>Design and direction</h2>
      </div>
      <p style={{color: "var(--ink-50)", maxWidth: "var(--measure-narrow)", alignItems: "center", textAlign: "center", font: "var(--type-0)", marginInline: "auto"}}>Selected projects, organised as a grid of images with notes on process and material.</p>
      <div style={{display: "grid", gridTemplateColumns: "repeat(3,minmax(0,1fr))", gap: "var(--space-between-groups)"}}>
        <figure style={{display: "flex", flexDirection: "column", gap: "var(--space-micro)"}}>
          <img src={"https://picsum.photos/400/300?img=1"} alt={"Field Notes"} style={{border: "var(--stroke-thin) solid var(--paper-30)", boxShadow: "var(--elev-1)", maxWidth: "var(--measure-full)", borderRadius: "var(--radius-m)"}} />
          <h2 style={{color: "var(--ink-100)", font: "var(--type-0)", fontWeight: "var(--weight-med)"}}>Field Notes</h2>
          <small style={{color: "var(--ink-50)", font: "var(--type-_1)"}}>Material studies in colour and form</small>
        </figure>
        <figure style={{display: "flex", flexDirection: "column", gap: "var(--space-micro)"}}>
          <img src={"https://picsum.photos/400/300?img=2"} alt={"Signal System"} style={{border: "var(--stroke-thin) solid var(--paper-30)", boxShadow: "var(--elev-1)", maxWidth: "var(--measure-full)", borderRadius: "var(--radius-m)"}} />
          <h2 style={{color: "var(--ink-100)", font: "var(--type-0)", fontWeight: "var(--weight-med)"}}>Signal System</h2>
          <small style={{color: "var(--ink-50)", font: "var(--type-_1)"}}>Identity and motion for a record label</small>
        </figure>
        <figure style={{display: "flex", flexDirection: "column", gap: "var(--space-micro)"}}>
          <img src={"https://picsum.photos/400/300?img=3"} alt={"Long Format"} style={{border: "var(--stroke-thin) solid var(--paper-30)", boxShadow: "var(--elev-1)", maxWidth: "var(--measure-full)", borderRadius: "var(--radius-m)"}} />
          <h2 style={{color: "var(--ink-100)", font: "var(--type-0)", fontWeight: "var(--weight-med)"}}>Long Format</h2>
          <small style={{color: "var(--ink-50)", font: "var(--type-_1)"}}>Editorial layout for a printed run</small>
        </figure>
      </div>
      <small style={{color: "var(--ink-50)", font: "var(--type-_1)"}}>Built with Valoric</small>
    </div>
  );
}
