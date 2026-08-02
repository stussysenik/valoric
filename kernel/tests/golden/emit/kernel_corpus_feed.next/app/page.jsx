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
          <h1>Feed</h1>
          <div>
            {posts.map((item) => (
              <div key={item.key}>
                <li style={{display: "flex", flexDirection: "column", gap: "var(--space-micro)"}}>
                  <h2>{item.author}</h2>
                  <p>{item.body}</p>
                </li>
              </div>
            ))}
          </div>
          <button type="button" onClick={on_open}>Post</button>
        </div>
      )}
      {at === "one" && (
        <div style={{display: "flex", flexDirection: "column", gap: "var(--space-within-group)"}}>
          <h1>Post</h1>
          <button type="button" onClick={on_back}>Feed</button>
        </div>
      )}
    </div>
  );
}
