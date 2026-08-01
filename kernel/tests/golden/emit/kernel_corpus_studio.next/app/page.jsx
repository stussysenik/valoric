"use client";

import { useState } from "react";

export default function App() {
  const [none, setNone] = useState(0);

  return (
    <div style={{display: "flex", flexDirection: "column", gap: "var(--space-between-sections)", backgroundColor: "var(--paper-0)", maxWidth: "var(--measure-wide)", padding: "var(--space-page)", marginInline: "auto"}}>
      <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)", alignItems: "center", textAlign: "center", padding: "var(--space-between-sections)"}}>
        <span style={{color: "var(--ink-100)", font: "var(--type-7)", fontFamily: "var(--type-serif)", fontWeight: "var(--weight-light)", letterSpacing: "var(--track-tight)"}}>Studio</span>
        <span style={{color: "var(--ink-30)", font: "var(--type-1)"}}>—</span>
        <span style={{color: "var(--ink-70)", font: "var(--type-1)", letterSpacing: "var(--track-wide)"}}>Design, direction, and software</span>
      </div>
      <span style={{color: "var(--ink-50)", maxWidth: "var(--measure-narrow)", alignItems: "center", textAlign: "center", font: "var(--type-0)", marginInline: "auto"}}>We make things that live on screens — identities that move, publications that read like spaces, and tools that feel like they belong to the people using them.</span>
      <div style={{display: "grid", gridTemplateColumns: "repeat(3,minmax(0,1fr))", gap: "var(--space-between-groups)"}}>
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)"}}>
          <img src={"https://picsum.photos/600/450?img=64"} alt={"Field Notes"} style={{border: "var(--stroke-hair) solid var(--paper-30)", boxShadow: "var(--elev-1)", maxWidth: "var(--measure-full)", borderRadius: "var(--radius-s)"}} />
          <span style={{color: "var(--blue-70)", font: "var(--type-mono_1)", letterSpacing: "var(--track-wide)"}}>PROJECT</span>
          <span style={{color: "var(--ink-100)", font: "var(--type-1)", fontWeight: "var(--weight-med)"}}>Field Notes</span>
          <span style={{color: "var(--ink-70)", maxWidth: "var(--measure-text)", font: "var(--type-0)", marginInline: "auto"}}>Material studies in colour, type and form for a biannual publication.</span>
        </div>
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)"}}>
          <img src={"https://picsum.photos/600/450?img=65"} alt={"Signal System"} style={{border: "var(--stroke-hair) solid var(--paper-30)", boxShadow: "var(--elev-1)", maxWidth: "var(--measure-full)", borderRadius: "var(--radius-s)"}} />
          <span style={{color: "var(--red-60)", font: "var(--type-mono_1)", letterSpacing: "var(--track-wide)"}}>PROJECT</span>
          <span style={{color: "var(--ink-100)", font: "var(--type-1)", fontWeight: "var(--weight-med)"}}>Signal System</span>
          <span style={{color: "var(--ink-70)", maxWidth: "var(--measure-text)", font: "var(--type-0)", marginInline: "auto"}}>Identity, motion and environment for an independent record label.</span>
        </div>
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)"}}>
          <img src={"https://picsum.photos/600/450?img=66"} alt={"Long Format"} style={{border: "var(--stroke-hair) solid var(--paper-30)", boxShadow: "var(--elev-1)", maxWidth: "var(--measure-full)", borderRadius: "var(--radius-s)"}} />
          <span style={{color: "var(--amber-60)", font: "var(--type-mono_1)", letterSpacing: "var(--track-wide)"}}>PROJECT</span>
          <span style={{color: "var(--ink-100)", font: "var(--type-1)", fontWeight: "var(--weight-med)"}}>Long Format</span>
          <span style={{color: "var(--ink-70)", maxWidth: "var(--measure-text)", font: "var(--type-0)", marginInline: "auto"}}>Editorial design and art direction for a printed journal on slow living.</span>
        </div>
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)"}}>
          <img src={"https://picsum.photos/600/450?img=67"} alt={"Common Ground"} style={{border: "var(--stroke-hair) solid var(--paper-30)", boxShadow: "var(--elev-1)", maxWidth: "var(--measure-full)", borderRadius: "var(--radius-s)"}} />
          <span style={{color: "var(--green-60)", font: "var(--type-mono_1)", letterSpacing: "var(--track-wide)"}}>PROJECT</span>
          <span style={{color: "var(--ink-100)", font: "var(--type-1)", fontWeight: "var(--weight-med)"}}>Common Ground</span>
          <span style={{color: "var(--ink-70)", maxWidth: "var(--measure-text)", font: "var(--type-0)", marginInline: "auto"}}>Wayfinding, signage and digital presence for a civic cultural centre.</span>
        </div>
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)"}}>
          <img src={"https://picsum.photos/600/450?img=68"} alt={"Thread"} style={{border: "var(--stroke-hair) solid var(--paper-30)", boxShadow: "var(--elev-1)", maxWidth: "var(--measure-full)", borderRadius: "var(--radius-s)"}} />
          <span style={{color: "var(--blue-60)", font: "var(--type-mono_1)", letterSpacing: "var(--track-wide)"}}>PROJECT</span>
          <span style={{color: "var(--ink-100)", font: "var(--type-1)", fontWeight: "var(--weight-med)"}}>Thread</span>
          <span style={{color: "var(--ink-70)", maxWidth: "var(--measure-text)", font: "var(--type-0)", marginInline: "auto"}}>E-commerce identity and platform design for a materials atelier.</span>
        </div>
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)"}}>
          <img src={"https://picsum.photos/600/450?img=69"} alt={"Assembly"} style={{border: "var(--stroke-hair) solid var(--paper-30)", boxShadow: "var(--elev-1)", maxWidth: "var(--measure-full)", borderRadius: "var(--radius-s)"}} />
          <span style={{color: "var(--red-40)", font: "var(--type-mono_1)", letterSpacing: "var(--track-wide)"}}>PROJECT</span>
          <span style={{color: "var(--ink-100)", font: "var(--type-1)", fontWeight: "var(--weight-med)"}}>Assembly</span>
          <span style={{color: "var(--ink-70)", maxWidth: "var(--measure-text)", font: "var(--type-0)", marginInline: "auto"}}>Conference identity, campaign and live programme for a design gathering.</span>
        </div>
      </div>
      <span style={{color: "var(--ink-50)", alignItems: "center", textAlign: "center", font: "var(--type-_1)", letterSpacing: "var(--track-wide)"}}>Studio — Valoric</span>
    </div>
  );
}
