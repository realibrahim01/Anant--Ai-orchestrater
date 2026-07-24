# Anant — AI Operating Layer
## Software Architecture Document (Phase 1 / MVP)

**Version:** 1.0
**Status:** MVP Architecture — Implementation-Ready
**Audience:** Founding engineering team

---

## 1. Executive Summary

Anant is not a chatbot bolted onto a code editor. It is an **operating layer** that sits between a human and their machine, translating intent into verified, executed outcomes. The MVP focuses on four capability pillars — coding, Windows automation, browser automation, and website generation — unified by a single control loop: **Understand → Plan → Act → Verify → Remember**.

The MVP ships as a **native Windows desktop application built in Flutter**, not a web app. This is a meaningful architectural shift, not a skin change: a native desktop client sits *on* the machine it's automating, which means it can hold a direct, low-latency channel to the OS (win32 APIs, filesystem, clipboard, process control) via platform channels, instead of proxying every OS interaction through a remote backend. The system splits into a **local execution surface** (the Flutter app plus a native side-service for OS-level tool calls) and a **cloud/backend reasoning surface** (Orchestrator, AI Core, Model Router, Memory) — local for anything latency- or privacy-sensitive, cloud for anything reasoning- or storage-heavy.

The defining architectural bet of this system is that **verification is a first-class citizen, not an afterthought**. Every other AI coding/automation tool treats "the model said it's done" as sufficient. Anant treats every task as unverified until a deterministic or model-based check confirms it — build passes, screenshot matches intent, DOM state matches expectation, file exists with expected content. This single decision drives most of the architecture: the Verification Engine is a peer of the Planner and Executor, not a subroutine of either, and the orchestrator will not close a task without a Verification Engine signal.

The second defining bet is **cost-aware model routing as a core primitive**, not a config flag. Different sub-tasks in one user request (intent parsing, planning, code editing, OCR, embedding, summarizing an error log) have wildly different reasoning/cost profiles. Anant routes each unit of work independently rather than pinning a whole conversation to one model.

The third bet is a **rule engine that sits in front of the AI Core**, so that deterministic, low-risk, high-frequency automations (e.g., "when I paste a Figma link, always run the design-import skill") never touch a paid model call at all. This is a cost and latency optimization and a trust optimization — deterministic paths are auditable in a way that LLM decisions are not.

---

## 2. Functional Requirements

| Capability | MVP Scope |
|---|---|
| AI Coding Assistant | Read/edit workspace, run build/tests, iterate on errors, commit |
| Windows Automation | Launch apps, manage files, run terminal, Git ops, clipboard, folder watch |
| Browser Automation | Navigate, fill forms, screenshot, extract DOM, verify UI |
| Website Generation | Doc → brand extraction → scaffold → build → verify → iterate |
| Rule-Based Automation | Deterministic trigger→action pairs, no model call required |
| Skill System | Versioned, permissioned, hot-loadable capability plugins |
| Context Awareness | Workspace, git state, clipboard, open files/tabs, recent tasks |
| Basic Memory | Session (short-term) + persistent (long-term, RAG-backed) |
| Model Routing | Multi-provider routing by cost/latency/capability/confidence |

Explicitly out of scope for Phase 1: voice interface, multi-agent swarms, mobile sync, autonomous open-web research, home automation. These are deferred to keep the trust surface (permissions, sandboxing, verification) small enough to get right before expanding it.

---

## 3. Non-Functional Requirements

- **Security first**: every tool execution passes through a single Permission Engine choke point; no skill calls the OS/filesystem/browser directly.
- **Determinism where possible**: rule engine and verification engine prefer deterministic checks over LLM judgment; LLM judgment is the fallback, not the default.
- **Auditability**: every AI decision (intent, plan, tool call, verification verdict) is logged as a structured, replayable event.
- **Cost control**: token spend is a tracked resource with budgets per user/task, not an unbounded pass-through.
- **Local-first privacy option**: local LLM routing available for privacy-sensitive context (file contents, clipboard) before cloud calls are made, where feasible.
- **Graceful degradation**: loss of one tool/provider does not crash the orchestration loop — it triggers fallback routing or a user confirmation prompt.
- **Extensibility**: new skills, tools, and models are additive — no core loop changes required to add a skill.

---

## 4. High-Level Architecture

```
┌───────────────────────────────────────────────────────────────────────┐
│              WINDOWS DESKTOP CLIENT (Flutter, native Win32 host)       │
│  Chat · Workspace · Project Explorer · Timeline · Memory Viewer       │
│  ─────────────────────────────────────────────────────────────────   │
│  Local Execution Host (in-process via platform channels / FFI):       │
│    Filesystem · Clipboard · Process launch · Git CLI · Folder watch   │
│    Win32 window/app control · Local secrets vault (DPAPI)             │
└───────────────────────────────┬─────────────────────────────────────--┘
                                 │ REST + WebSocket (cloud reasoning calls
                                 │ + browser/docker/heavier tool calls)
┌───────────────────────────────▼─────────────────────────────────────--┐
│                          BACKEND API GATEWAY                          │
│         Auth · Rate Limiting · Request Routing · Session              │
└───────────────────────────────┬─────────────────────────────────────--┘
                                 │
┌───────────────────────────────▼─────────────────────────────────────--┐
│                       EXECUTIVE ORCHESTRATOR                          │
│   (state machine coordinating the loop below, per task)               │
│                                                                         │
│   Rule Engine → Intent Engine → Context Manager → Memory Layer        │
│        → Planner → Skill Manager → Model Router                       │
│        → Tool Execution Layer → Verification Engine → Response        │
└───────────────────────────────┬─────────────────────────────────────--┘
                                 │
        ┌────────────────────────┼────────────────────────┐
        ▼                        ▼                         ▼
  Security Layer         Logging & Monitoring        Persistence Layer
  (permissions,          (structured events,          (Postgres, Redis,
   sandbox, secrets)      metrics, traces)             Vector DB, Object store)
```

The Executive Orchestrator is implemented as a **finite-state machine per task**, not a single long-running prompt loop. This matters: it means task state (current stage, retries, partial results) is a serializable object the backend can persist, resume after a crash, and expose to the desktop Timeline in real time — instead of being trapped inside a model's context window.

**Why split local vs. cloud instead of putting everything in the backend?** Windows automation (launching apps, watching folders, reading clipboard, running Git) is latency-sensitive and inherently local — routing it through a remote API adds a round trip for no benefit and widens the attack surface (credentials/file contents leaving the machine unnecessarily). The Flutter desktop client therefore hosts a **Local Execution Host** — a Dart-side module talking to native Win32 code through Flutter's platform channels (and FFI for anything platform channels can't reach) — that executes filesystem, clipboard, process, and Git tool calls *in-process*, still gated by the same Security Layer permission contract, just evaluated locally. Browser automation, Docker, and MCP-server tool calls, along with all AI reasoning (planning, model routing, verification), still go to the backend, since those either need heavier runtimes than a desktop process should own, or need the persistence/scale a server provides.

---

## 5. Component Architecture

### 5.1 Executive Orchestrator

- **Purpose**: Own the task lifecycle from submission to closure.
- **Responsibilities**: instantiate the task state machine, sequence the pipeline stages, handle retries/backoff, decide when a task is "done" (only on Verification Engine PASS), emit lifecycle events to Logging.
- **Inputs**: raw user request + session ID.
- **Outputs**: task result object `{status, artifacts, verification_report, cost, timeline}`.
- **Internal workflow**: `CREATED → RULE_CHECK → INTENT → CONTEXT → MEMORY → PLAN → SKILL_SELECT → ROUTE → EXECUTE → VERIFY → (loop to PLAN on FAIL, up to N retries) → DONE | FAILED`.
- **Communication**: internal event bus (pub/sub) so the frontend Timeline can subscribe to stage transitions without polling.
- **Failure handling**: each stage has a typed error channel; unrecoverable errors surface a user-facing confirmation ("I couldn't verify the build passed — want me to keep trying, or should I show you the error?") rather than silently failing.
- **Scalability**: orchestrator instances are stateless workers reading/writing task state to Postgres/Redis, so any worker can pick up any task — horizontal scaling by adding workers.

### 5.2 Rule Engine

- **Purpose**: Handle deterministic trigger→action automations without invoking an LLM.
- **Responsibilities**: match incoming request/context against user-defined rules (e.g., "if folder X gets a new .psd, run asset-export skill"), short-circuit the AI Core when a rule fully matches.
- **Inputs**: request text, context snapshot, watched-folder/file events.
- **Outputs**: either a direct skill invocation (bypassing Intent/Planner) or a "no match, continue to AI Core" signal.
- **Internal workflow**: rules are stored as structured condition/action pairs (not free text), evaluated in priority order, first full match wins.
- **Failure handling**: rule execution failures fall back to the standard AI Core pipeline rather than failing the request outright.
- **Scalability**: rule evaluation is O(rules) per event; rules are indexed by trigger type so evaluation only touches relevant rules, not the full set.

### 5.3 Intent Engine

- **Purpose**: Classify what the user actually wants when no rule matched.
- **Responsibilities**: map free text + context to a structured intent object (`{domain: "coding"|"browser"|"website"|"windows"|"chat", confidence, entities}`).
- **Inputs**: user message, recent conversation turns, active workspace metadata.
- **Outputs**: `IntentResult` consumed by the Planner and Model Router (low-confidence intents route to a cheaper clarification pass instead of a full plan).
- **Internal workflow**: cheap local/small-model classification first; only escalates to a larger model if confidence is below threshold or the request is multi-domain.
- **Failure handling**: ambiguous intent triggers a clarifying question rather than a guessed plan — cheaper to ask than to execute the wrong workflow.
- **Scalability**: stateless, horizontally scaled; classification model is small enough to run many instances cheaply.

### 5.4 Context Manager

- **Purpose**: Assemble the minimum sufficient context for the current task, not the maximum available context.
- **Responsibilities**: pull workspace file tree, git status/diff, clipboard, open browser tabs, recent task history; then **filter** based on intent (a "fix my React project" request pulls package.json/src tree/build errors, not the whole repo blob).
- **Inputs**: `IntentResult`, raw context sources (filesystem, git, OS hooks).
- **Outputs**: `ContextBundle` — a token-budgeted, relevance-ranked package.
- **Internal workflow**: relevance scoring (recency, file-type match to intent domain, explicit references in the user message) trims context before it ever reaches a model, which is the primary token-cost lever in the whole system.
- **Failure handling**: missing context sources (e.g., git not initialized) degrade gracefully — the bundle just omits that section rather than erroring.
- **Scalability**: context gathering is parallelized across sources (filesystem read, git status, clipboard read run concurrently, not sequentially).

### 5.5 Memory Layer

- **Purpose**: Give the system continuity across sessions without re-sending full history every time.
- **Responsibilities**: maintain short-term (current session, in-memory/Redis) and long-term (persistent, embedded, retrievable) memory.
- **Inputs**: task summaries, explicit user "remember this" statements, recurring patterns detected across tasks.
- **Outputs**: `MemoryContext` merged into the Context Manager's bundle.
- **Internal workflow**: on task completion, a lightweight summarization pass writes a compact record (not raw transcript) to long-term storage; embeddings are generated for that record for later RAG retrieval.
- **Failure handling**: memory retrieval failures degrade to "no memory context" rather than blocking the task.
- **Scalability**: vector search is the bottleneck at scale — mitigated with per-user namespace partitioning and periodic expiration/compaction of low-value memories (see §8).

### 5.6 Planner

- **Purpose**: Turn an intent + context into an ordered, verifiable sequence of skill invocations.
- **Responsibilities**: task decomposition, dependency ordering (e.g., "install deps" before "run build"), attaching a verification criterion to each step up front.
- **Inputs**: `IntentResult`, `ContextBundle`, `MemoryContext`, available skills from Skill Manager.
- **Outputs**: `Plan` — an ordered list of `{skill, params, expected_verification}`.
- **Internal workflow**: the planner is explicitly required to define what "success" looks like for each step *before* execution — this is what makes the Verification Engine's job tractable instead of open-ended.
- **Failure handling**: a step that fails verification triggers a **replan**, not a blind retry — the Planner receives the failure detail and can change approach (e.g., different fix strategy) rather than repeating the same failing action.
- **Scalability**: plans are cached/templated per intent-domain so common workflows (React build-fix loop) don't re-derive structure from scratch every time.

### 5.7 Skill Manager

- **Purpose**: Own the registry of capabilities and their contracts.
- **Responsibilities**: load/validate skill manifests, enforce declared permissions, select the concrete skill implementation for a planned step, version compatibility checks.
- **Inputs**: `Plan` steps.
- **Outputs**: bound, permission-checked skill handles ready for execution.
- **Internal workflow**: each skill is a self-contained package: `{metadata, tools[], permissions[], prompt_template, execution_flow, verification_hook, version}`. The manager validates the skill's declared permissions against the Security Layer's policy for this user *before* handing it to the Tool Execution Layer.
- **Failure handling**: version mismatch or missing permission blocks execution with an explicit, user-visible reason (never a silent no-op).
- **Scalability**: skills are hot-loadable — new skill packages can be registered without redeploying the orchestrator.

### 5.8 Model Router

- **Purpose**: Select the right model for each unit of work, not for the whole conversation.
- **Responsibilities**: route intent classification, planning, code generation, vision/OCR, and embedding calls independently, each to the cheapest model that meets a confidence/capability threshold.
- **Inputs**: task type, required capability (reasoning/coding/vision/embedding), context size, current provider latency/cost telemetry.
- **Outputs**: provider + model selection, plus a fallback chain.
- **Internal workflow**: routing table example —

| Work unit | Primary | Fallback | Rationale |
|---|---|---|---|
| Intent classification | Small local/fast model | Claude Sonnet | High frequency, low complexity |
| Planning / code editing | Claude Sonnet | GPT-4-class | Best cost/reasoning tradeoff for agentic coding |
| Vision verification (screenshots) | Claude (vision) | Dedicated OCR API | Needs layout+text understanding, not just OCR |
| Embeddings | Small embedding model | — | Cost-dominated, no reasoning needed |
| Long-context summarization | Gemini (long context) | Claude | Context-window economics favor Gemini here |

- **Failure handling**: provider timeout/error triggers automatic fallback to the next model in chain; three consecutive failures surface a user-facing degraded-mode notice.
- **Scalability**: router maintains a rolling window of latency/error-rate per provider to adapt routing live, not just from static config.

### 5.9 Tool Execution Layer

- **Purpose**: The only component allowed to touch the real world (filesystem, terminal, browser, OS, Git, Docker, MCP servers).
- **Responsibilities**: execute a single tool call inside a sandboxed context, capture stdout/stderr/exit codes/artifacts, return structured results.
- **Inputs**: bound skill + concrete parameters from the Planner/Skill Manager.
- **Outputs**: `ExecutionResult {success, output, artifacts, duration, resource_usage}`.
- **Internal workflow**: every tool adapter (filesystem, terminal, Win32 bridge, Git CLI wrapper, Playwright browser driver, Docker, MCP client) implements one shared interface so the orchestrator never branches on tool type. Adapters are split by execution locality: **local adapters** (filesystem, clipboard, process/Win32, Git, folder-watch) run inside the Flutter desktop client's Local Execution Host, invoked directly by the orchestrator's local-mode runner when a step is client-side; **remote adapters** (browser/Playwright, Docker, MCP) run in backend worker processes. The Planner/Skill Manager decide locality per step based on the skill's manifest, so the orchestrator's control flow is identical either way — only where the adapter call physically executes differs.
- **Failure handling**: timeouts and crashes are caught at the adapter boundary and returned as structured failures (never let a hung subprocess — local or remote — hang the orchestrator); a local adapter failure (e.g., client offline) surfaces distinctly from a remote one so the user knows whether it's their machine or the cloud service at fault.
- **Scalability**: long-running remote executions (builds, browser sessions) run in worker processes/containers, decoupled from the request/response cycle, reporting progress over the event bus; local executions report progress over the same client-side event stream that feeds the Timeline UI directly, without a network hop.

### 5.10 Verification Engine

- **Purpose**: Independently confirm that a step (and ultimately the whole task) actually achieved what the Planner said it would — the architectural centerpiece of the system.
- **Responsibilities**: run the `expected_verification` attached to each plan step: deterministic checks (build exit code, file diff, test pass) where possible, model-based checks (screenshot-vs-intent comparison, DOM assertion) where not.
- **Inputs**: `ExecutionResult` + the step's verification criterion.
- **Outputs**: `VerificationVerdict {pass|fail, evidence, confidence}`.
- **Internal workflow**: deterministic checks run first and are authoritative when available; LLM-based visual/semantic verification is used only when no deterministic signal exists (e.g., "does this look like a coherent business homepage").
- **Failure handling**: a FAIL verdict routes back to the Planner with evidence attached, driving a replan — not a blind repeat.
- **Scalability**: verification runs in parallel with logging/telemetry capture so it doesn't add latency beyond the check itself.

### 5.11 Security Layer

- **Purpose**: Single choke point for what the system is allowed to do to the user's machine and accounts.
- **Responsibilities**: permission policy evaluation, secrets/API key encryption at rest, sandboxing of tool execution, confirmation-dialog triggering for destructive/irreversible actions, audit logging, role-based access control for multi-seat use.
- **Inputs**: every Tool Execution Layer call, before it runs.
- **Outputs**: allow / deny / require-confirmation decision.
- **Internal workflow**: permissions are declared per-skill (from its manifest) and matched against a per-user policy; anything touching destructive filesystem ops, payments, or credential access requires an explicit UI confirmation regardless of skill declaration.
- **Failure handling**: default-deny — an ambiguous or unrecognized permission request is blocked, not allowed-by-default.
- **Scalability**: policy evaluation is a pure function over (skill permissions, user policy) — cacheable and stateless.

### 5.12 Logging & Monitoring

- **Purpose**: Make every AI/system decision replayable and auditable.
- **Responsibilities**: structured event capture for every stage transition, cost/token tracking per task, latency and error-rate metrics per model/tool, alerting.
- **Inputs**: events from every other component.
- **Outputs**: queryable event store (for the Timeline/Logs UI) + metrics (for ops dashboards).
- **Internal workflow**: append-only event log per task ID, with a separate rollup metrics pipeline so dashboards aren't querying raw event volume directly.
- **Failure handling**: logging is fire-and-forget from the orchestrator's perspective (a logging outage must never block task execution).
- **Scalability**: event ingestion via a message queue, decoupling producers (orchestrator stages) from the storage/indexing consumer.

---

## 6. AI Core Processing Pipeline (Detailed)

```
User Request
   │
   ▼
Rule Matching ──── full match? ──▶ Direct Skill Invocation ──▶ Tool Execution ──▶ Verification
   │ no match
   ▼
Intent Detection (cheap model) ── low confidence? ──▶ Clarifying Question
   │ confident
   ▼
Context Collection (parallelized, filtered by intent domain)
   │
   ▼
Memory Retrieval (RAG over long-term store, session state from short-term)
   │
   ▼
Planning (Claude Sonnet — decompose into steps, each with a verification criterion)
   │
   ▼
Skill Selection (Skill Manager binds each step to a permissioned skill)
   │
   ▼
Model Routing (per-step model assignment)
   │
   ▼
Tool Execution (sandboxed, adapter per tool type)
   │
   ▼
Verification (deterministic first, model-based fallback)
   │
   ├── FAIL ──▶ back to Planning with evidence (bounded retries)
   │
   ▼ PASS
Response + Memory write-back + Logging
```

The key departure from a typical "agent loop" is that **planning and verification are separated from execution by contract, not just by code organization**: a plan step is not "call the model and see what happens," it is "call this skill with these params, and here specifically is how we'll know it worked." This is what makes the replan-on-failure loop converge instead of thrashing.

---

## 7. Skill System

Each skill is a versioned package:

```
skills/
  coding/
    manifest.json        # metadata, permissions, version
    tools.json            # which Tool Execution Layer adapters it needs
    prompts/
      plan_template.md
      fix_template.md
    verification.js        # how to check success (exit code, diff, test run)
  git/
  website/
  windows/
  browser/
  docker/
  terminal/
  filesystem/
```

`manifest.json` example shape:

```json
{
  "name": "coding.fix-project",
  "version": "1.2.0",
  "permissions": ["fs.read", "fs.write", "terminal.exec", "browser.launch"],
  "tools": ["filesystem", "terminal", "playwright"],
  "verification": "build-exit-code+visual-diff"
}
```

Skills are additive: the Skill Manager discovers new packages at startup (and can hot-reload in dev mode) without changes to the Orchestrator, Planner, or Router — new capability is a new folder, not a core code change.

---

## 8. Context & Memory Systems

**Context filtering** is the primary token-cost control. Rather than dumping full repo/browser state into a prompt, the Context Manager scores each candidate context item by: (1) explicit mention in the user's message, (2) recency of modification, (3) domain match to the detected intent, (4) size cost vs. marginal relevance. Only items above a relevance threshold, up to a token budget, are included.

**Memory tiers**:
- **Short-term**: current session state in Redis — recent turns, active workspace pointer, in-flight task state. TTL'd to session length.
- **Long-term**: Postgres for structured facts (project metadata, user preferences, rule definitions) + a vector store for semantic recall of past task summaries.
- **Embedding pipeline**: on task completion, a compact summary (not the raw transcript) is embedded and stored, tagged with project/user/domain metadata for scoped retrieval.
- **Expiration**: long-term memories decay in retrieval priority over time unless reinforced (referenced again, explicitly pinned by the user); periodic compaction merges near-duplicate memories to keep the index lean.
- **Caching**: frequently retrieved memory bundles (e.g., "this project's conventions") are cached at the Context Manager level to avoid a vector search on every single request.

---

## 9. Model Routing Strategy (Expanded)

Routing decisions are made per work-unit against a scored table of: cost per token, observed latency, task-capability fit (coding/reasoning/vision/embedding), current context size, and a rolling confidence score per provider for that task type. A local LLM is preferred for privacy-sensitive context enrichment (e.g., summarizing file contents before they leave the machine) where a local model meets the quality bar; otherwise the request escalates to cloud models. Claude Sonnet is the default reasoning/coding engine given its cost/quality balance for agentic, tool-using workflows; GPT and Gemini are fallback/alternate routes for specific strengths (Gemini for very long context, GPT as a secondary coding fallback). OCR-specific APIs are used instead of a general vision model when the task is pure text extraction, since that's both cheaper and more accurate than asking a general model to OCR.

---

## 10. Tool Layer & Isolation

Every tool integration — filesystem, terminal, Git, Windows APIs, browser (Playwright), VS Code, MCP servers, Docker — implements a shared `ToolAdapter` interface (`execute(params) -> ExecutionResult`) regardless of whether it executes locally or on the backend. This uniformity is what lets the Tool Execution Layer sandbox *all* tools the same way rather than special-casing each one: each adapter call runs inside a scoped execution context (restricted working directory, resource/time limits, no ambient credentials — secrets are injected per-call from the Security Layer, never held by the adapter).

**Native Windows integration specifics**: the Flutter client reaches Win32 (window enumeration/focus, process launch, shell operations) through platform channels backed by a small C++/Dart:FFI native plugin, rather than shelling out to PowerShell for everything — this keeps common operations (launch app, focus window, read clipboard) fast and typed instead of parsing subprocess text output. Heavier or rarer OS operations (registry edits, service control) still go through a sandboxed subprocess with output capture, same as terminal commands. Git and terminal adapters invoke local CLIs directly from the Local Execution Host with the working directory locked to the active project root. Browser automation still runs remotely via Playwright in an isolated browser profile per task, since a full browser engine isn't something the desktop client should own directly — it's launched and controlled by the backend worker, with screenshots/DOM data streamed back for verification.

---

## 11. Security Architecture

- **Permission Engine**: declarative, skill-scoped permissions matched against per-user policy; default-deny.
- **Secrets/API keys**: encrypted at rest (envelope encryption), decrypted only inside the Tool Execution Layer's sandbox for the duration of a single call.
- **Confirmation dialogs**: mandatory for destructive filesystem ops, payments, credential access, and any first-time use of a new skill against a new project.
- **Audit logs**: immutable, append-only record of every permission decision and tool execution, queryable from the frontend Logs view.
- **Role-based access**: supports future multi-seat use (owner/admin/member) even though Phase 1 is single-user, so the schema doesn't need to change later.
- **Sandboxing**: filesystem access is scoped to declared workspace roots; terminal execution runs in a restricted shell profile.

---

## 12. Technology Stack

| Layer | Choice | Why |
|---|---|---|
| Frontend | Flutter (Windows desktop target), Dart | Single codebase for a native, multi-panel desktop UI with good performance for a complex window (chat, workspace, timeline all live simultaneously) |
| Client state management | Riverpod | Testable, compile-safe DI for a client with many independent, long-lived streams (task timeline, logs, memory viewer) updating concurrently |
| Client networking | `dio` (REST) + `web_socket_channel` (WS streaming) | Typed REST client with interceptors for auth/retry; WS for live task stage streaming from the backend |
| Native OS bridge | Flutter platform channels + a thin C++/Win32 native plugin, `dart:ffi` for lower-level calls | Direct, typed access to Win32 (window control, process launch, clipboard) instead of shelling out for everything |
| Local secrets storage | Windows DPAPI via a native plugin | OS-native encryption at rest for locally cached credentials, no custom crypto to maintain |
| Backend | Node.js (NestJS) or Python (FastAPI) | Strong DI support, typed contracts, good WebSocket support |
| Database | PostgreSQL | Relational integrity for users/projects/tasks/rules |
| Vector DB | pgvector (Postgres extension) initially; Qdrant if scale demands | Avoids a second database system in the MVP; upgrade path is clean |
| Cache | Redis | Session state, short-term memory, rate limiting |
| Message Queue | Redis Streams (MVP) → NATS/Kafka at scale | Keeps infra minimal early, clear upgrade path |
| AI Framework | Direct provider SDKs behind the Model Router (no heavy agent framework dependency) | Avoids being boxed in by a third-party agent abstraction that doesn't fit the verification-first design |
| Browser Automation | Playwright | Cross-browser, robust screenshotting/DOM access |
| Containerization | Docker | Sandboxed tool execution, consistent dev/prod parity |
| CI/CD | GitHub Actions | Standard, integrates with Git-based workflows the product itself automates |
| Monitoring | OpenTelemetry + Grafana/Prometheus | Vendor-neutral tracing across the multi-stage pipeline |
| Testing | Vitest/Jest (frontend), Pytest/Jest (backend), Playwright (E2E) | Matches stack choices above |

---

## 13. Folder Structure

```
aegis/
├── apps/
│   ├── web/                      # Frontend
│   │   ├── src/
│   │   │   ├── components/
│   │   │   ├── features/
│   │   │   │   ├── chat/
│   │   │   │   ├── workspace/
│   │   │   │   ├── timeline/
│   │   │   │   ├── memory-viewer/
│   │   │   │   └── settings/
│   │   │   ├── state/
│   │   │   └── api/
│   └── api/                      # Backend
│       ├── src/
│       │   ├── modules/
│       │   │   ├── auth/
│       │   │   ├── tasks/
│       │   │   ├── projects/
│       │   │   ├── memory/
│       │   │   ├── rules/
│       │   │   └── skills/
│       │   ├── orchestrator/
│       │   │   ├── rule-engine/
│       │   │   ├── intent-engine/
│       │   │   ├── context-manager/
│       │   │   ├── planner/
│       │   │   ├── model-router/
│       │   │   ├── tool-execution/
│       │   │   └── verification-engine/
│       │   ├── security/
│       │   └── logging/
├── packages/
│   ├── skills/                    # skill packages (see §7)
│   ├── tool-adapters/             # filesystem, terminal, browser, git, docker, mcp
│   └── shared-types/
├── infra/
│   ├── docker/
│   └── ci/
└── docs/
```

---

## 14. API Design (REST, MVP surface)

```
POST   /auth/login
POST   /auth/refresh

GET    /projects
POST   /projects
GET    /projects/:id

POST   /tasks                     # submit a new request → creates task
GET    /tasks/:id                 # task status + timeline
GET    /tasks/:id/artifacts

GET    /memory                    # list long-term memory entries
DELETE /memory/:id

GET    /rules
POST   /rules
PATCH  /rules/:id
DELETE /rules/:id

GET    /skills                    # installed skill registry
PATCH  /skills/:id/permissions

GET    /logs/:taskId

GET    /settings
PATCH  /settings
```

WebSocket channel `ws://.../tasks/:id/stream` pushes stage-transition events for the Timeline UI in real time (rule matched → intent detected → planning → executing step N → verifying → done).

---

## 15. Database Schema (Core Entities)

```
users(id, email, password_hash, role, created_at)
api_keys(id, user_id, provider, encrypted_key, created_at)
projects(id, user_id, name, workspace_path, git_remote, created_at)
tasks(id, project_id, user_id, request_text, status, plan_json, created_at, completed_at)
task_steps(id, task_id, skill_name, params_json, execution_result_json, verification_verdict, retry_count)
rules(id, user_id, trigger_json, action_json, priority, enabled)
skills(id, name, version, manifest_json, enabled)
memory_entries(id, user_id, project_id, summary, embedding, source_task_id, created_at, last_referenced_at)
logs(id, task_id, stage, payload_json, created_at)
sessions(id, user_id, started_at, last_active_at)
```

`task_steps` is deliberately its own table (not nested JSON only) so the Verification Engine's verdict per step is queryable independently — this is what powers the Timeline UI showing per-step pass/fail rather than only a task-level status.

---

## 16. Sequence Diagrams (Key Flows)

**Coding fix loop:**
```
User → API: POST /tasks {"fix my React project"}
API → Orchestrator: create task
Orchestrator → RuleEngine: match? no
Orchestrator → IntentEngine: classify → "coding.fix"
Orchestrator → ContextManager: gather workspace+git+errors
Orchestrator → MemoryLayer: retrieve project conventions
Orchestrator → Planner: build step plan
Orchestrator → SkillManager: bind "coding.fix-project"
Orchestrator → ModelRouter: assign Claude Sonnet to edit step
Orchestrator → ToolExecution: edit files, run build
ToolExecution → Orchestrator: build FAILED, error log
Orchestrator → VerificationEngine: check exit code → FAIL
VerificationEngine → Planner: replan with error evidence
Orchestrator → ToolExecution: apply fix, rerun build
ToolExecution → Orchestrator: build PASSED
Orchestrator → ToolExecution: launch browser, screenshot
Orchestrator → VerificationEngine: visual check → PASS
Orchestrator → ToolExecution: git commit
Orchestrator → API → User: task complete + artifacts
```

**Website generation, memory retrieval, and model routing flows follow the same shape** (Rule → Intent → Context → Memory → Plan → Route → Execute → Verify → Respond), differing only in which skills and verification criteria are attached to each step — which is precisely why the pipeline is designed as one generic loop rather than a bespoke flow per capability.

---

## 17. Scalability Strategy

- **Horizontal scaling**: Orchestrator workers are stateless; task state lives in Postgres/Redis, so any worker instance can pick up any task.
- **Background workers**: long-running executions (builds, browser sessions, doc processing) run as separate worker processes consuming from the task queue, decoupled from the request/response path.
- **Caching**: routing decisions, permission evaluations, and frequently retrieved memory bundles are cached; context relevance scoring avoids recomputation for unchanged workspace state.
- **Lazy loading**: skill packages and their prompt templates load on first use, not at boot, keeping cold-start light.
- **Streaming**: task stage transitions and model token output stream over WebSocket rather than polling.
- **Rate limiting**: per-user and per-provider limits enforced at the API Gateway and Model Router respectively, preventing one runaway task from exhausting a shared provider quota.
- **Retry strategy**: bounded, exponential backoff at the tool-execution level; bounded replan count at the Planner level (never infinite fix loops).
- **Failure recovery**: task state is checkpointed after each stage, so a crashed worker's task resumes from the last completed stage rather than restarting from scratch.

---

## 18. Future Expansion Plan (Post-MVP)

- Multi-agent decomposition for tasks that genuinely parallelize (e.g., independent frontend/backend fixes) — deferred because it multiplies the verification surface before the single-agent verification loop is proven.
- Autonomous web research — deferred pending stronger sandboxing/permission controls around unbounded internet access.
- Voice interface as an additional input modality feeding the same Intent Engine.
- Mobile companion for task monitoring (read/approve, not full execution) using the same Timeline/Logs APIs.
- Home automation as an additional Tool Adapter category, reusing the existing permission/verification model rather than a new subsystem.

---

*End of document.*