# Anant — Flutter App Build Tasks

## Phase 1: Foundation & Design System
- [x] Read full architecture document
- [x] Set up pubspec.yaml with all required dependencies (Riverpod, dio, web_socket_channel, etc.)
- [x] Create design system (theme, colors, typography, constants)

## Phase 2: App Structure & Navigation
- [x] Create app shell with multi-panel desktop layout
- [x] Left sidebar navigation (Chat, Workspace, Timeline, Memory, Settings)
- [x] Main content area router

## Phase 3: Feature Screens
- [x] Chat screen with message bubbles, input, streaming indicator
- [x] Task Timeline screen (step-by-step task stages with pass/fail badges)
- [x] Project Explorer / Workspace screen
- [x] Memory Viewer screen
- [x] Settings screen — API Keys (per-provider brand colors, model variant chips, masked key display/reveal, real save/remove via notifier)
- [x] Settings screen — Rules, Skills, Preferences panels
- [x] Chat model indicator dynamically reads active model from API keys provider

## Phase 4: State Management
- [x] Models: Task, TaskStep, Project, Message, MemoryEntry, Rule, Skill, ApiKeyEntry + ApiModelVariant
- [x] Providers: chat, tasks, projects, memory, settings (apiKeys with updateKey/removeKey/selectModel)
- [x] Mock data — 6 providers: Anthropic, OpenAI, Google, OpenRouter, Mistral, Groq with real model variants

## Phase 5: Polish
- [ ] Animations and transitions
- [ ] Loading states, empty states, error states
- [ ] App icon and branding
