"use client";

import { useState } from "react";

export default function App() {
  const [images, setImages] = useState([{alt: "Mountains", key: "g0", url: "/img/mountains.png"}, {alt: "Ocean", key: "g1", url: "/img/ocean.png"}, {alt: "Forest", key: "g2", url: "/img/forest.png"}]);

  return (
    <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)"}}>
      <span>Gallery</span>
      <div>
        {images.map((item) => (
          <div key={item.key}>
            <div style={{display: "flex", flexDirection: "column", gap: "var(--space-micro)"}}>
              <span>{item.alt.toUpperCase()}</span>
              <span>{item.url}</span>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}
