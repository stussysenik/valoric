"use client";

export default function App() {
  return (
    <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)", backgroundColor: "var(--paper-20)", maxWidth: "var(--measure-full)", padding: "var(--space-between-sections)"}}>
      <small style={{color: "var(--ink-70)", font: "var(--type-mono0)"}}>hello@studio</small>
      <small style={{color: "var(--ink-50)", font: "var(--type-mono0)"}}>Made in Valoric</small>
    </div>
  );
}
