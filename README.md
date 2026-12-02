# Anant: an AI operating layer

**Anant sits between a person and their Windows PC and turns intent into verified, executed outcomes.**
It is not a chatbot bolted onto an editor: every task runs through one loop, **Understand → Plan → Act → Verify → Remember**, and nothing is marked done until a check confirms it.

This repo holds the Phase 1 architecture, a Flutter desktop MVP of the UI, and a NestJS backend skeleton.

## The three bets

1. **Verification is first-class.** The Verification Engine is a peer of the Planner and Executor, not a subroutine. A task closes only on a verification signal: the build passes, the file exists with the expected content, the DOM or a screenshot matches intent.
2. **Cost-aware model routing per sub-task.** Intent parsing, planning, code editing, OCR and log summarising have very different cost and reasoning needs, so each unit of work is routed on its own instead of pinning a whole conversation to one model.
3. **A rule engine in front of the AI.** Deterministic, high-frequency automations ("when I paste a Figma link, run the design-import skill") never touch a paid model. Cheaper, faster, and auditable.

## MVP scope

| Capability | Phase 1 |
| --- | --- |
| AI coding assistant | Read/edit the workspace, run builds and tests, iterate on errors, commit |
| Windows automation | Launch apps, manage files, terminal, Git, clipboard, folder watch |
| Browser automation | Navigate, fill forms, screenshot, extract DOM, verify UI |
| Website generation | Brief → brand extraction → scaffold → build → verify → iterate |
| Rules, skills, memory | Trigger→action rules, versioned skills, session + long-term memory |

Out of scope for Phase 1: voice, multi-agent swarms, mobile sync, open-web research.

## Architecture at a glance

```
Flutter desktop client (Win32 host)
  Chat · Workspace · Timeline · Memory · Settings
  Local execution: filesystem, clipboard, processes, Git, window control
        │  REST + WebSocket
NestJS backend
  Gateway (auth, sessions) → Executive Orchestrator
    Rule Engine → Intent Engine → Context Manager → Memory
    → Planner → Skill Manager → Model Router
    → Tool Execution (behind one Permission Engine) → Verification Engine
  Prisma (Postgres) · Redis · structured event log
```

The full design, including requirements, security model and data flow, is in [`ai-operating-layer-architecture.md`](ai-operating-layer-architecture.md).

## What's built

- **Desktop app (`ai/`)**: Flutter with Riverpod. Screens for chat (streaming indicator, suggestion chips), task timeline (per-step pass/fail badges, retries, evidence), workspace (file explorer, Git status, build log), memory viewer and settings (API keys, rules, skills, token budget, privacy toggles). Runs on mock data. See [`ai/README.md`](ai/README.md).
- **Backend (`backend/`)**: NestJS modules for the orchestrator stages (intent engine, planner, model router, rule engine, tool execution, verification engine, context manager), a Socket.IO task gateway, a permission service, Prisma and Redis services.

## Run it

```bash
# Desktop app
cd ai
flutter pub get
flutter run -d windows

# Backend
cd backend
cp .env.example .env
npm install
npm run prisma:generate
npm run start:dev
```

## Status

Phase 1 UI is done on mock data. Next: wire the app to the backend over WebSocket, then make the verification engine real for the coding pillar (build/test signals) first.

---

Built by [Ibrahim Shaikh](https://github.com/realibrahim01).
