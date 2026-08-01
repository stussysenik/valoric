"use client";

import { useState } from "react";

export default function App() {
  const [at, setAt] = useState("feed");
  const [posts, setPosts] = useState([{author: "System", body: "Welcome to Valoric", key: "p0"}, {author: "User", body: "First post", key: "p1"}]);

  function on_open() {
    setAt("one");
  }

  function on_back() {
    setAt("feed");
  }

  return (
    <div>
      {at === "feed" && (
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)"}}>
          <span>Feed</span>
          <div>
            {posts.map((item) => (
              <div key={item.key}>
                <div style={{display: "flex", flexDirection: "column", gap: "var(--space-micro)"}}>
                  <span>{item.author}</span>
                  <span>{item.body}</span>
                </div>
              </div>
            ))}
          </div>
          <button type="button" onClick={on_open}>Post</button>
        </div>
      )}
      {at === "one" && (
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)"}}>
          <span>Post</span>
          <button type="button" onClick={on_back}>Feed</button>
        </div>
      )}
    </div>
  );
}
