package main

import (
	"encoding/json"
	"fmt"
	"io"
	"log"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"time"
)

var startTime = time.Now()

func main() {
	repoRoot := getRepoRoot()
	storeDir := filepath.Join(repoRoot, "store")
	staticDir := repoRoot

	valoricd := startValoricd(repoRoot, storeDir)
	defer func() {
		if valoricd != nil && valoricd.Process != nil {
			valoricd.Process.Kill()
		}
	}()

	mux := http.NewServeMux()

	mux.HandleFunc("/healthz", handleHealth)

	mux.HandleFunc("/ui/", handleStatic(staticDir))
	mux.HandleFunc("/ds/", handleStatic(staticDir))
	mux.HandleFunc("/bin/", handleStatic(staticDir))

	mux.HandleFunc("/site/", handleSite(repoRoot))

	mux.HandleFunc("/v0/", handleSyncProxy)
	mux.HandleFunc("/c/", handleSyncProxy)

	mux.HandleFunc("/api/store", handleStoreList(storeDir))
	mux.HandleFunc("/api/generate", handleGenerate(repoRoot))

	addr := ":8080"
	log.Printf("valoric serving at http://127.0.0.1%s", addr)
	log.Printf("workbench: http://127.0.0.1%s/ui/", addr)
	srv := &http.Server{Addr: addr, Handler: loggingMiddleware(mux)}

	if err := srv.ListenAndServe(); err != nil && err != http.ErrServerClosed {
		log.Fatal(err)
	}
}

func getRepoRoot() string {
	execPath, err := os.Executable()
	if err != nil {
		cwd, _ := os.Getwd()
		return cwd
	}
	dir := filepath.Dir(execPath)
	for {
		if _, err := os.Stat(filepath.Join(dir, "AGENTS.md")); err == nil {
			return dir
		}
		parent := filepath.Dir(dir)
		if parent == dir {
			cwd, _ := os.Getwd()
			return cwd
		}
		dir = parent
	}
}

func startValoricd(root, store string) *exec.Cmd {
	bin := filepath.Join(root, "bin", "valoricd", "Valoricd")
	if _, err := os.Stat(bin); os.IsNotExist(err) {
		log.Printf("valoricd binary not found at %s; sync API will return 502", bin)
		return nil
	}
	cmd := exec.Command(bin, "--listen", "127.0.0.1:4640", "--store", store)
	cmd.Stdout = os.Stdout
	cmd.Stderr = os.Stderr
	cmd.Dir = root
	if err := cmd.Start(); err != nil {
		log.Printf("failed to start valoricd: %v", err)
		return nil
	}
	time.Sleep(200 * time.Millisecond)
	log.Printf("valoricd started (pid %d)", cmd.Process.Pid)
	return cmd
}

func handleHealth(w http.ResponseWriter, r *http.Request) {
	json.NewEncoder(w).Encode(map[string]interface{}{
		"status":    "ok",
		"uptime":    time.Since(startTime).String(),
		"version":   "valoric/0.1",
		"service":   "valoric-backend",
	})
}

func handleStatic(root string) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		fs := http.FileServer(http.Dir(root))
		fs.ServeHTTP(w, r)
	}
}

func handleSite(root string) http.HandlerFunc {
	siteDir := filepath.Join(root, "bin", "site")
	fs := http.FileServer(http.Dir(siteDir))
	return func(w http.ResponseWriter, r *http.Request) {
		cleaned := strings.TrimPrefix(r.URL.Path, "/site")
		if cleaned == "" {
			cleaned = "/"
		}
		r.URL.Path = cleaned
		fs.ServeHTTP(w, r)
	}
}

var valoricdBase = "http://127.0.0.1:4640"

func handleSyncProxy(w http.ResponseWriter, r *http.Request) {
	target := fmt.Sprintf("%s%s", valoricdBase, r.URL.RequestURI())

	req, err := http.NewRequest(r.Method, target, r.Body)
	if err != nil {
		http.Error(w, err.Error(), http.StatusInternalServerError)
		return
	}
	req.Header = r.Header.Clone()

	resp, err := http.DefaultClient.Do(req)
	if err != nil {
		http.Error(w, fmt.Sprintf("sync daemon unavailable: %v", err), http.StatusBadGateway)
		return
	}
	defer resp.Body.Close()

	for k, vv := range resp.Header {
		for _, v := range vv {
			w.Header().Add(k, v)
		}
	}
	w.WriteHeader(resp.StatusCode)
	io.Copy(w, resp.Body)
}

func handleStoreList(store string) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		if r.Method != "GET" {
			http.Error(w, "method not allowed", http.StatusMethodNotAllowed)
			return
		}
		entries, _ := os.ReadDir(store)
		var creations []string
		for _, e := range entries {
			if e.IsDir() && !strings.HasPrefix(e.Name(), ".") {
				creations = append(creations, e.Name())
			}
		}
		json.NewEncoder(w).Encode(map[string]interface{}{
			"creations": creations,
			"count":     len(creations),
		})
	}
}

func loggingMiddleware(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		start := time.Now()
		path := r.URL.Path
		if r.URL.RawQuery != "" {
			path += "?" + r.URL.RawQuery
		}
		log.Printf("→ %s %s", r.Method, path)
		next.ServeHTTP(w, r)
		log.Printf("← %s %s (%s)", r.Method, path, time.Since(start).Round(time.Millisecond))
	})
}

type GenerateResponse struct {
	Success bool   `json:"success"`
	Document string `json:"document,omitempty"`
	Error    string `json:"error,omitempty"`
	Attempts int    `json:"attempts,omitempty"`
	Duration string `json:"duration,omitempty"`
	Trail    string `json:"trail,omitempty"`
}

func handleGenerate(root string) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		if r.Method != "POST" {
			http.Error(w, "POST required", http.StatusMethodNotAllowed)
			return
		}
		var req struct {
			Prompt string `json:"prompt"`
		}
		if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
			http.Error(w, "bad request: "+err.Error(), http.StatusBadRequest)
			return
		}
		if req.Prompt == "" {
			http.Error(w, "prompt is required", http.StatusBadRequest)
			return
		}

		start := time.Now()
		cmd := exec.Command("neko",
			filepath.Join(root, "bin", "golem.n"),
			req.Prompt,
		)
		cmd.Dir = root
		out, err := cmd.CombinedOutput()
		duration := time.Since(start).Round(time.Millisecond).String()

		resp := GenerateResponse{Duration: duration}

		if err != nil {
			resp.Success = false
			resp.Error = fmt.Sprintf("golem failed: %v\n%s", err, string(out))
		} else {
			lines := strings.Split(string(out), "\n")
			var docLines []string
			var trailLines []string
			inTrail := false
			for _, l := range lines {
				if strings.HasPrefix(l, "refused") || strings.HasPrefix(l, "failed") {
					resp.Success = false
					resp.Error = strings.Join(lines, "\n")
					inTrail = true
				}
				if l == "" || strings.HasPrefix(l, "·") || strings.HasPrefix(l, "accepted") || strings.HasPrefix(l, "refused") || strings.HasPrefix(l, "failed") || strings.HasPrefix(l, "wrote") {
					if strings.HasPrefix(l, "accepted") {
						parts := strings.Split(l, " ")
						for _, p := range parts {
							var val int
							if _, err := fmt.Sscanf(p, "%d", &val); err == nil && val > 0 {
								resp.Attempts = val
							}
						}
					}
					if strings.HasPrefix(l, "refused") {
						inTrail = true
					}
					continue
				}
				if inTrail {
					trailLines = append(trailLines, l)
				} else {
					docLines = append(docLines, l)
				}
			}

			doc := strings.Join(docLines, "\n")
			if doc != "" {
				resp.Success = true
				resp.Document = doc
			}
			if len(trailLines) > 0 {
				resp.Trail = strings.Join(trailLines, "\n")
			}
		}

		w.Header().Set("Content-Type", "application/json")
		json.NewEncoder(w).Encode(resp)
	}
}

func init() {
	// Allow overriding the valoricd base URL
	if v := os.Getenv("VALORICD_ADDR"); v != "" {
		if !strings.HasPrefix(v, "http") {
			v = "http://" + v
		}
		valoricdBase = v
	}
}
