"use client";

export default function App() {
  return (
    <div style={{display: "flex", flexDirection: "column", gap: "var(--space-between-sections)", backgroundColor: "var(--paper-0)", maxWidth: "var(--measure-text)", padding: "var(--space-page)", marginInline: "auto"}}>
      <h1 style={{color: "var(--ink-100)", font: "var(--type-5)"}}>Studio</h1>
      <p style={{color: "var(--ink-70)", font: "var(--type-1)"}}>Design and software, made in one place.</p>
      <small style={{color: "var(--ink-50)", font: "var(--type-mono0)"}}>Open Monday to Friday</small>
    </div>
  );
}
