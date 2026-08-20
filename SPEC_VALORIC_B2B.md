# VALORIC — B2B Agentic Infrastructure

> **The always-on runtime for autonomous AI agents.**
> Supervision trees for your agents. Hot upgrades while they run. A Phoenix LiveView that never sleeps.

---

## 1. THE THESIS (the one-sentence pitch)

**Every company will run AI agents 24/7 within 3 years. None of them have infrastructure that can promise an agent won't silently die at 3 AM. Valoric is the agent runtime that treats agent failure the way Erlang treated telecom failures: as a first-class, expected, automatically-recovered event — not a PagerDuty incident.**

### The core belief

The agent problem is not a prompt problem. It is an **infrastructure problem**. LangChain solved "how do I chain calls." LangGraph solved "how do I express flow." Nobody solved "how do I guarantee my 500 agents survive a pod restart, a provider outage, a context explosion, and a silent logic bug — all without waking anyone up."

Elixir already solved this problem for telecom switches in 1986. We are applying that exact solution to AI agents.

---

## 2. THE PROBLEM (validated, named, sharp)

### 2.1 — The Silent Death Tax

Production AI agents fail in ways that are invisible:

| Failure Mode | Frequency | Current "Solution" |
|---|---|---|
| Context window overflow | Every 8-12 hours | Manual restart + lost state |
| LLM provider 502 | 2-4x/day per agent | Retry with exponential backoff (still drops work) |
| Tool call schema drift | Weekly | Redeploy |
| Rate limit cascade | Under load | Circuit breaker → all agents halt |
| Memory leak in tool sandbox | Every 3-5 days | OOM kill → restart loop |
| Hallucinated "done" state | Continuous | Human audit (if they catch it) |

**The current stack is a string of incubators pretending to be a factory.**

### 2.2 — The Concurrency Ceiling

Python/Node agent frameworks collapse at ~200 concurrent agents. The reasons:

- GIL (Python) or single-threaded event loop (Node)
- No process isolation — one agent's memory leak kills the supervision tree
- No back-pressure — all agents fire at the LLM simultaneously at minute 0
- No state durability — restarting means re-running hours of tool calls

### 2.3 — The Multi-tenancy Gap

SaaS companies want to offer agents as a feature. They cannot, because:

- One tenant's agent cascade affects every other tenant
- No tenant-level resource quotas exist in any agent framework
- No tenant-level observability — logs are a shared firehose
- No tenant-level billing attribution

---

## 3. THE PRODUCT (what Valoric B2B actually is)

### 3.1 — One Sentence

**Valoric is a self-hosted or managed agent runtime that runs your agents as supervised OTP processes — with guaranteed recovery, tenant isolation, provider failover, and a real-time Phoenix LiveView control plane.**

### 3.2 — The Four Pillars

```
┌─────────────────────────────────────────────────────────────────┐
│                    VALORIC CONTROL PLANE                        │
│              (Phoenix LiveView · Real-time Dashboard)           │
│  Agent Fleet · Tenant Isolation · Cost Attribution · Traces    │
├─────────────────────────────────────────────────────────────────┤
│                    VALORIC RUNTIME (BEAM VM)                    │
│                                                                 │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────────────┐  │
│  │  Supervision  │  │   Provider   │  │  Durable Execution   │  │
│  │    Trees      │  │   Gateway    │  │  (Event Sourced)     │  │
│  │  (per-agent)  │  │ (multi-LLM)  │  │  (tool call ledger)  │  │
│  └──────────────┘  └──────────────┘  └──────────────────────┘  │
│                                                                 │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────────────┐  │
│  │   Tenant     │  │   Tool       │  │  Workflow            │  │
│  │  Isolation   │  │  Sandbox    │  │  Orchestrator        │  │
│  │ (quotas,     │  │ (port proc  │  │  (DAG + re-entrant   │  │
│  │  billing)    │  │  per call)  │  │   checkpoints)       │  │
│  └──────────────┘  └──────────────┘  └──────────────────────┘  │
├─────────────────────────────────────────────────────────────────┤
│                    VALORIC SUBSTRATE (Elixir/OTP)               │
│  GenServer · Task.Supervisor · Registry · ETS · PubSub         │
│  Phoenix Channels · Broadway · Nebulex · Ecto · Axon           │
└─────────────────────────────────────────────────────────────────┘
```

### 3.3 — What You Get

1. **Agent OS** — define agents as OTP behaviors; Valoric supervises them
2. **LLM Router** — Anthropic, OpenAI, Gemini, Azure, Bedrock, local — with automatic failover, cost routing, rate-limit-aware scheduling
3. **Durable Workflows** — multi-step agent workflows that survive restarts (event-sourced via Axon + Postgres)
4. **Tenant Layer** — hard isolation, per-tenant quotas, per-tenant billing, per-tenant observability
5. **Live Dashboard** — Phoenix LiveView showing every agent, every call, every dollar, in real-time
6. **Tool Sandbox** — each tool call runs in a supervised, timeout-enforced, resource-limited process
7. **Realtime API** — WebSocket + REST for third-party integration (you embed agent capability into your product)

---

## 4. THE ARCHITECTURE (Elixir module map)

### 4.1 — App Structure (Umbrella)

```
valoric/
├── apps/
│   ├── valoric_core/          # OTP behaviors, agent lifecycle, supervision
│   ├── valoric_runtime/       # BEAM process tree, scheduling, recovery
│   ├── valoric_provider/      # LLM gateway, routing, failover, cost tracking
│   ├── valoric_workflows/     # Durable execution, event sourcing, checkpoints
│   ├── valoric_tenants/       # Multi-tenancy, quotas, isolation, billing
│   ├── valoric_tools/         # Sandboxed tool execution, port management
│   ├── valoric_dashboard/     # Phoenix LiveView control plane
│   ├── valoric_api/           # REST + GraphQL surface
│   ├── valoric_realtime/      # Phoenix Channels, presence, streaming
│   └── valoric_kernel/        # Agent DSL (the Valoric Lisp → Elixir compiler)
├── config/
├── rel/                       # Releases, hot upgrades, clustering
└── mix.exs
```

### 4.2 — Core OTP Architecture

```elixir
# === VALORIC CORE — The Supervision Tree ===

# Root supervisor: one per node
defmodule Valoric.DynamicSupervisor do
  # Uses :one_for_one strategy
  # Spawns a TenantSupervisor per active tenant
end

# Per-tenant supervisor
defmodule Valoric.Tenants.TenantSupervisor do
  # Isolates one tenant's agents from another's failures
  # Enforces resource quotas at the process level
  # Strategy: :one_for_one — one tenant agent dies, others survive
end

# Per-agent GenServer — the heart of the product
defmodule Valoric.Agents.Agent do
  use GenServer, restart: :transient

  # State:
  #   - tenant_id
  #   - agent_def (compiled DSL)
  #   - context window (rolling, token-budgeted)
  #   - current workflow state
  #   - provider preference + failover chain
  #   - tool sandbox pid
  #   - cost accumulator
  #   - last_checkpoint (Axon event)

  # Why GenServer and not Agent:
  #   GenServer gives us handle_info for async events (channel messages,
  #   provider timeouts, tool call results) without polling.
end

# Per-tool-call supervised task
defmodule Valoric.Tools.Sandbox do
  use Task, restart: :temporary

  # Runs each tool call in an isolated process
  # Enforces timeout (default 30s, configurable per tool)
  # Captures stdout/stderr
  # Reports back via message, not polling
end
```

### 4.3 — Provider Gateway (the LLM multiplexer)

```elixir
defmodule Valoric.Provider.Gateway do
  @moduledoc """
  Routes LLM calls across providers with:
  - Cost-aware routing (cheapest capable model first)
  - Latency-aware routing (if p99 > threshold, promote to faster model)
  - Automatic failover (if Anthropic 502s, retry on OpenAI with format adapter)
  - Rate-limit tracking (per-provider, per-tenant, per-window)
  - Token budget enforcement (hard ceiling per agent per day)
  """

  # Core concept: a "provider chain" is an ordered list with fallback rules.
  # Example: [{Anthopus, [opus, sonnet]}, {OpenAI, [o1, gpt4o]}, {Gemini, [pro]}]
  # If Anthropic rate-limits, we transparently fall through.
  # Format differences (tool call schema, system prompt placement) are normalized
  # by adapter modules — no agent code changes needed.

  # Implementation: Broadway pipeline
  #   Producer → RateLimiter → Router → Adapter → HTTP → ResponseHandler
  # Broadway gives us back-pressure for free.
end

defmodule Valoric.Provider.Adapter do
  @moduledoc """
  Normalizes provider-specific request/response formats.
  Each adapter is a behavior:
    - to_provider/2  — convert Valoric canonical form → provider form
    - from_provider/1 — convert provider response → Valoric canonical form
    - stream_chunk/1  — normalize streaming deltas

  Providers are rows in this module, not separate libraries.
  """
end
```

### 4.4 — Durable Workflows (event-sourced agent execution)

```elixir
defmodule Valoric.Workflows.Executor do
  @moduledoc """
  Agent workflows that survive restarts.

  Each workflow is a sequence of steps. Each step is an event.
  Events are persisted to Postgres via Commanded (or hand-rolled event store).

  On restart:
    1. Load last checkpoint from event store
    2. Rebuild context window from event log
    3. Resume from last incomplete step
    4. Idempotent tool calls: tool calls include a dedup key,
       replaying an already-completed call returns the cached result.

  This is NOT LangGraph. LangGraph persists state in-memory and loses it on crash.
  Valoric persists to Postgres before each tool call executes.
  """
end
```

### 4.5 — Tenant Isolation

```elixir
defmodule Valoric.Tenants.Isolation do
  @moduledoc """
  Hard multi-tenancy guarantees:

  1. Process isolation — each tenant gets its own supervisor subtree.
     Tenant A's agent loop cannot take down Tenant B's agents.

  2. Resource quotas — enforced via process count limits and ETS counters:
     - max_agents_per_tenant
     - max_concurrent_tool_calls
     - max_dollars_per_day
     - max_context_tokens_per_agent
     - max_requests_per_minute (provider rate limits)

  3. Observability isolation — logs, traces, and metrics are scoped by tenant_id.
     Tenant A cannot see Tenant B's traces (via telemetry metadata).

  4. Billing attribution — every LLM call records tenant_id, agent_id, model,
     tokens, cost. Aggregated via ETS → hourly flush to billing events.
  """
end
```

### 4.6 — Phoenix LiveView Dashboard

```elixir
defmodule ValoricDashboardWeb.AgentLive.Index do
  @moduledoc """
  Real-time agent fleet view. Subscribes via Phoenix PubSub to:
    - Agent lifecycle events (started, completed, failed, restarted)
    - Provider health (p99 latency, error rate, current routing)
    - Cost burn rate (real-time $/hour per tenant)
    - Active workflow states

  No polling. PubSub delivers state changes in <5ms.
  The dashboard IS the product's trust layer — customers pay because they can SEE
  their agents are alive.
  """
end

defmodule ValoricDashboardWeb.TenantLive.Show do
  @moduledoc """
  Per-tenant drill-down:
    - Agent list with status, context utilization, current task
    - Provider usage breakdown (which model, how much it cost)
    - Workflow timeline (event-sourced, replayable)
    - Error log with one-click retry
    - Quota meters (agent count $, context, rate)
  """
end
```

### 4.7 — Agent DSL (the Valoric Lisp compiler → Elixir)

This is where Valoric's existing kernel work (IR, Lisp, corpus) becomes the **competitive moat**. Instead of defining agents in YAML or Python decorators, you define them in Valoric Lisp — a Lisp that compiles down to the Valoric runtime:

```lisp
;; Example: A customer support triage agent
(agent triage-agent
  (provider-chain [anthropic/sonnet, openai/gpt4o])
  (system-prompt "You classify support tickets...")
  (tools [search-knowledge-base, escalate-to-human, lookup-order])
  (memory :rolling-window 8192)
  (budget {:tokens 500000 :dollars 5.0 :per :day})
  (on-timeout :escalate)
  (workflow
    (step :classify
      (llm "Classify this ticket: {{ticket.body}}"
           :output-schema ticket-classification))
    (step :retrieve
      (tool search-knowledge-base
            {:query (:classification.step)})
      (when (:confidence classification) < 0.7))
    (step :respond
      (llm "Draft a response based on {{retrieve.results}}")))
```

This Lisp **compiles to Elixir AST**, which means it runs natively on the BEAM. There is no interpreter, no runtime penalty. The agent definition *is* an Elixir GenServer specification.

The compilation pipeline:

```
Valoric Lisp → Reader (S-expressions)
             → Expander (macro expansion, IR)
             → Typechecker (Dialyxir)
             → Elixir AST → BEAM bytecode
```

**This is the moat.** Nobody else can offer "your agent definition compiles to a supervised OTP process" because nobody else has the Valoric kernel to compile to.

---

## 5. THE RUNTIME GUARANTEES (what makes this sell)

| Guarantee | How We Prove It |
|---|---|
| Agent auto-recovery | Supervision tree restarts failed agents in <100ms; customer sees agent "was down for 0.1s" |
| Zero-downtime deploys | OTP hot code upgrade — agents keep their process state across deploys |
| Provider failover | If all providers down, agents queue and resume; no work lost |
| Tenant isolation | Process-level supervisor separation; memory usage per tenant visible in dashboard |
| Cost ceiling | Hard dollar cap per agent per day; agent pauses at cap, doesn't overspend |
| Context durability | Event-sourced workflow state; restart replays from last checkpoint, not from zero |
| Observability | OpenTelemetry traces for every LLM call, tool call, agent state transition |

### The Demo That Sells

> "Watch this." — Kill the node running 500 agents. Watch them restart on the node next door in 3 seconds, resume from their last checkpoint, and continue. No work lost. No human woken up.

That demo has never been given before because no one has ever built this. **That demo is Valoric.**

---

## 6. THE API SURFACE (how customers integrate)

### 6.1 — REST

```
POST   /api/v1/tenants                    # Create tenant
GET    /api/v1/tenants/:id/agents         # List agents
POST   /api/v1/tenants/:id/agents         # Deploy agent
GET    /api/v1/tenants/:id/agents/:id     # Agent status
POST   /api/v1/tenants/:id/agents/:id/invoke  # Trigger agent
DELETE /api/v1/tenants/:id/agents/:id     # Terminate agent
GET    /api/v1/tenants/:id/costs          # Cost attribution
GET    /api/v1/tenants/:id/quota          # Quota usage
GET    /api/v1/tenants/:id/traces         # OpenTelemetry traces
```

### 6.2 — WebSocket (Agent Streaming Channel)

```elixir
# Client subscribes to agent_id
# Receives: reasoning tokens, tool call start, tool call result, state transitions
# Sends: user messages, pause/resume commands

channel "agent:*", ValoricWeb.AgentChannel
# Events:
#   - :agent.thinking        — streaming reasoning
#   - :agent.tool_call       — tool invoked, args visible
#   - :agent.tool_result     — tool completed, result
#   - :agent.state_change    — e.g., classify → retrieve
#   - :agent.budget_warning  — 80% of token/dollar budget consumed
#   - :agent.escalated       — human intervention needed
#   - :agent.completed       — final output
```

### 6.3 — SDKs

```
npm i @valoric/sdk        # TypeScript / Node
pip install valoric       # Python
gem install valoric       # Ruby
# The SDK just wraps the REST + WebSocket API
# Agents run on Valoric. SDK is a thin client.
```

---

## 7. PRICING

### 7.1 — Model

| Tier | Target | Price |
|---|---|---|
| **Startup** | Solo devs, small teams | $99/mo — 10 agents, 1M tokens, 1 tenant |
| **Growth** | SaaS companies adding AI features | $499/mo — 100 agents, 20M tokens, 5 tenants, dashboard |
| **Scale** | Companies with serious agent fleets | $2,499/mo — 1,000 agents, 200M tokens, unlimited tenants, SSO |
| **Enterprise** | Anything bigger | Custom — self-hosted, SLA, dedicated support |

**Key pricing insight:** We charge for *agent-hours* (time an agent is running), not per LLM call. The LLM cost is pass-through (BYOK or Valoric-provisioned at cost+10%). This aligns our incentives: we make money when agents are productive, not when they burn tokens.

### 7.2 — Why Not Usage-Based on Tokens?

Token billing incentivizes inefficiency. We want customers to build *efficient* agents that do more with fewer tokens. If we charged per token, we'd benefit from their waste. By charging per agent-hour, we benefit from their efficiency — and from their scale.

---

## 8. THE COMPETITIVE LANDSCAPE

| Competitor | What They Do | What They DON'T Do |
|---|---|---|
| **LangGraph** | Agent workflow DAG | No supervision, no failover, no multi-tenancy |
| **CrewAI** | Multi-agent coordination | No runtime guarantees, no recovery |
| **AutoGen** | Microsoft's agent framework | Single-node only, no production hardening |
| **Dify** | Visual agent builder | No BEAM, no real concurrency model |
| **OpenAI Assistants** | Managed agents | Vendor lock-in, no tenant isolation, no self-host |
| **n8n** | Workflow automation | Not agentic, no LLM-native scheduling |
| **Valoric** | **Agent runtime with OTP supervision** | — |

**The moat is three layers deep:**

1. **Technical moat** — OTP supervision trees for agents is not a feature; it's an architectural property that requires BEAM. No Python/Node framework can replicate it without rewriting their runtime.

2. **Moat of time** — Building a production-grade agent runtime takes 2-3 years. We're starting now. Competitors are optimizing for developer experience, not for "agent survived a data center fire."

3. **Moat of definition** — Valoric Lisp compiles agent definitions to OTP process specifications. An agent written in Valoric Lisp is *guaranteed* to have certain runtime properties (supervision, recovery, quota enforcement) that no other agent definition language can offer because no other language compiles to a BEAM process spec.

---

## 9. THE GO-TO-MARKET

### Phase 1 — "Agent Infrastructure for Builders" (Months 1-4)

- Target: AI-focused dev teams at 50-500 person companies
- Channel: Hacker News "Show HN", Elixir community, AI Discord servers
- Message: "Your agents are running on a web server. They should be running on a supervision tree."
- Deliverable: Open-source core ($0 tier), managed cloud ($99+), documented benchmarks

### Phase 2 — "Agent Infrastructure as a Feature" (Months 4-8)

- Target: B2B SaaS companies that want to add AI agents to their product
- Channel: Partner with SaaS platforms, integration marketplace
- Message: "Add AI agents to your product in one afternoon. We handle the runtime."
- Deliverable: White-label SDK, tenant isolation, billing integration, usage-based pricing for SaaS platforms

### Phase 3 — "The Agent Operating System" (Months 8-14)

- Target: Enterprises with 500+ agents across departments
- Channel: Direct sales, case studies, conference talks
- Message: "Run 10,000 agents across 4 regions. Zero downtime. Full audit trail."
- Deliverable: Self-hosted deployment, clustering, region-aware scheduling, SOC 2

---

## 10. THE TECHNICAL BUILD PLAN (what to build, in order)

### Milestone 1 — "One Agent Survives" (Weeks 1-3)

```
[ ] Umbrella app structure
[ ] Valoric Core: Agent GenServer with supervision
[ ] Provider Gateway: Anthropic + OpenAI with failover
[ ] Agent DSL: Valoric Lisp → Elixir AST compiler (basic)
[ ] Single-agent invoke via REST endpoint
[ ] Dashboard: one page showing agent status (basic)
[ ] Deploy to fly.io / Gigalixir
```

**Demo:** Define an agent in Valoric Lisp, deploy it, kill it, watch it restart, continue where it left off.

### Milestone 2 — "Many Agents, One Tenant" (Weeks 4-6)

```
[ ] Dynamic agent spawning via Task.Supervisor
[ ] Provider Gateway: add Gemini, Bedrock, rate limiting
[ ] Tool sandbox: supervised, timeout-enforced
[ ] Cost tracking per agent
[ ] Dashboard: agent fleet view with real-time updates
[ ] WebSocket channel for agent streaming
```

**Demo:** 50 agents running simultaneously, dashboard showing real-time status of all of them.

### Milestone 3 — "Many Tenants" (Weeks 7-9)

```
[ ] Tenant supervisor isolation
[ ] Per-tenant quotas (agents, tokens, dollars, rate)
[ ] Per-tenant observability scoping
[ ] Billing attribution system
[ ] REST API: full tenant CRUD
[ ] Dashboard: tenant drill-down views
```

**Demo:** Two tenants. One hits its quota. Its agents pause. The other tenant's agents are unaffected.

### Milestone 4 — "Durable Workflows" (Weeks 10-12)

```
[ ] Event sourcing via Axon/Commanded
[ ] Workflow DSL: steps, conditions, parallel branches
[ ] Checkpointing before each tool call
[ ] Replay from last checkpoint on restart
[ ] Idempotent tool calls (dedup keys)
[ ] Dashboard: workflow timeline view
```

**Demo:** 10-step workflow. Kill at step 7. Restart. Resumes at step 7 with full context.

### Milestone 5 — "Enterprise Ready" (Weeks 13-16)

```
[ ] Clustering: distributed agents across nodes
[ ] Hot code upgrades
[ ] OpenTelemetry integration
[ ] SSO / SAML
[ ] SOC 2 controls
[ ] Self-hosted deployment (Docker + K8s helm)
[ ] Enterprise pricing
```

**Demo:** Clustered deployment across 3 nodes. Kill one node. Agents redistribute. Zero work lost.

---

## 11. THE RISKS (and how we mitigate)

| Risk | Mitigation |
|---|---|
| Elixir talent pool is small | The DSL is Lisp; Lisp devs are used to niche. Pair with strong docs. BEAM performance is a selling point for engineers — attract the curious. |
| LLM providers could build this | They won't — their business model is selling API calls, not guaranteeing uptime. They optimize for throughput, not for your agent's survival. |
| Open-source alternatives emerge | Open-source Valoric Core. Charge for managed hosting, multi-tenancy, dashboard, enterprise features. The open-source core is the moat's outer wall. |
| Customers don't believe in supervision trees until they see it | The demo sells. Build the demo first. Make it the only thing on the landing page. |
| Token cost pass-through is thin margin | Margin is in agent-hours, not tokens. Agent-hours scale with fleet size, not with LLM usage. A customer with 1000 agents running 24/7 is profitable even at 10% markup on tokens. |

---

## 12. THE VISION (three years out)

In three years, Valoric runs **one million agents** across **four continents**. Customers don't think about "infrastructure" anymore — they think about "which agent does what." They write Valoric Lisp. The Lisp compiles to BEAM bytecode. The BEAM bytecode runs on Valoric clusters. The clusters heal themselves. The dashboard shows a single green dot that says "all agents nominal."

When something goes wrong — a provider goes down, a data center loses power, a tool starts returning garbage — Valoric handles it. The customer finds out about it in their Monday morning report, not their 3 AM pager.

**That's the product. That's the company. That's Valoric B2B.**

---

## 13. APPENDIX: Why Elixir Specifically (the engineering argument)

This is for the technical co-founder / first engineering hire / skeptical investor.

### The BEAM's advantages for agent infrastructure:

1. **Process isolation with shared-nothing memory.** Each agent runs in its own process. A runaway agent (infinite loop, memory leak) cannot corrupt another agent. When the runaway agent hits its memory limit, the BEAM kills *only that process*. The supervision tree restarts it. No Kubernetes pod restart. No 30-second cold start. <100ms recovery.

2. **Lightweight processes.** The BEAM handles 2 million processes per node on commodity hardware. Python handles ~200 threads. Node handles ~10,000 concurrent connections. This is not an incremental difference — it's a categorical one. Valoric can run 10,000 agents on a single node. LangGraph can run 200 on a single node.

3. **Preemptive scheduling.** The BEAM preempts processes after ~2,000 reductions (function calls). A runaway agent — one stuck in an infinite loop — gets killed automatically. No watchdog thread. No heartbeat timeout. It's built into the scheduler.

4. **Fault tolerance as a language feature.** `try/rescue` catches errors. Supervisors restart processes. Applications restart whole subtrees. This isn't something you bolt on — it's how the runtime was designed. Joe Armstrong's 1986 thesis: "Make it work, then make it survive." Valoric inherits that inheritance.

5. **Hot code upgrades.** Deploy new code without stopping agents. Agents keep their process state across the upgrade. This matters for SaaS companies that can't have maintenance windows.

6. **Native distribution.** BEAM clustering is built-in. `Node.connect(:node@host)` makes two nodes one cluster. Agents can migrate between nodes. If Node A dies, Node B detects it (via heartbeats) and restarts the agents that were running on Node A.

7. **Phoenix for real-time.** Every agent state change can be broadcast via Phoenix Channels to the dashboard in <5ms. No polling, no SSE hacks, no third-party WebSocket service. Phoenix is *the* reason Valoric's dashboard is real-time without being expensive to operate.

### The specific Elixir libraries we use and why:

| Library | Purpose | Why Not Something Else |
|---|---|---|
| **Broadway** | LLM request pipeline | Built-in back-pressure, exactly-once delivery, native concurrency |
| **Nebulex** | Caching (tool results, context windows) | Multi-level cache with TTL; sharded across cluster |
| **Ecto + Postgres** | Tenant data, billing, event store | The best database library in any language |
| **Commanded/Axon** | Event sourcing for workflows | First-class CQRS/ES; Battle-tested |
| **Registry** | Agent discovery | Built into OTP; distributed by default |
| **PubSub** | Real-time dashboard updates | Built into Phoenix; exactly what we need |
| **Telemetry** | Metrics, tracing | Standard Elixir observability; integrates with Grafana, Datadog |
| | | |

---

## 14. THE ASK (what this spec enables)

This spec is the engineering blueprint. The next step is:

1. **Validate the thesis** — Talk to 10 companies running AI agents in production. Ask them about their worst agent failure. Time the conversation. If the average horror story is longer than 90 seconds, we're right.

2. **Build Milestone 1** — One supervised agent, one provider chain, one REST endpoint, one dashboard page. Time box: 3 weeks. Team: 2 engineers (or 1 engineer who hasn't slept).

3. **Demo it to someone who pagers** — The SRE, the DevOps lead, the VP Engineering who's been up at 2 AM because an agent silently died. Their face tells you if this is a business.

4. **Ship it as open-source** — Put it on HN. The Elixir community will adopt it. The AI community will be skeptical until they see the demo. Then they'll convert.

---

*Valoric B2B: Because agents shouldn't need babysitters.*
*Agents need supervisors. OTP supervisors.*

**— End of Spec —**
