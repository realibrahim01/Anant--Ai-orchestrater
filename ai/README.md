# Anant — AI Operating Layer

> **Native Windows desktop app** — Flutter MVP  
> Understand → Plan → Act → Verify → Remember

---

## What Was Built (Phase 2 Complete)

The MVP Flutter desktop app implements the full UI shell described in the architecture document:

| Screen | Status | Description |
|--------|--------|-------------|
| **Chat** | ✅ Done | Message bubbles, streaming indicator, suggestion chips, inline markdown, task-linked messages |
| **Timeline** | ✅ Done | Task list + step-by-step detail panel with pass/fail badges, retry counts, evidence |
| **Workspace** | ✅ Done | File explorer, Git status panel, build output log |
| **Memory** | ✅ Done | RAG-indexed memory entries, relevance scores, tag search, delete |
| **Settings** | ✅ Done | API keys (with edit flow), Rules (toggle/delete), Skills (expand/collapse), Preferences (token budget, privacy toggles) |

**Architecture implemented:**
- Multi-panel desktop layout (sidebar + content area)
- Riverpod state management (all providers wired to mock data)
- Complete data models: `Task`, `TaskStep`, `ChatMessage`, `Project`, `MemoryEntry`, `Rule`, `Skill`, `ApiKeyEntry`
- `IndexedStack` navigation — all screens live in memory simultaneously (no re-render on tab switch)
- Dark theme design system (`AppTheme`) — violet/blue accent palette, Inter typography, glassmorphism cards
- Animated streaming indicator, nav badges, hover states, fade-in animations via `flutter_animate`

---

## Quick Start

### Prerequisites

1. **Install Flutter SDK** (Windows)  
   Download from: https://docs.flutter.dev/get-started/install/windows  
   Add `flutter/bin` to your `PATH`.

   ```powershell
   # Verify install
   flutter doctor
   ```

2. **Enable Windows desktop target**
   ```powershell
   flutter config --enable-windows-desktop
   ```

### Run the App

```powershell
# Navigate to the Flutter project
cd C:\ai\ai\ai

# Get dependencies
flutter pub get

# Run on Windows desktop (recommended)
flutter run -d windows

# Run on Chrome (also works, for quick preview)
flutter run -d chrome
```

### Build for Release (Windows executable)

```powershell
cd C:\ai\ai\ai
flutter build windows --release
# Output: build\windows\x64\runner\Release\anant.exe
```

---

## Project Structure

```
ai/ai/                          ← Flutter project root
├── pubspec.yaml                ← Dependencies
└── lib/
    ├── main.dart               ← Entry point (ProviderScope + MaterialApp.router)
    ├── core/
    │   ├── theme/
    │   │   └── app_theme.dart  ← Design system (colors, typography, gradients)
    │   ├── models/
    │   │   └── models.dart     ← All data models (Task, ChatMessage, Project, etc.)
    │   ├── providers/
    │   │   └── providers.dart  ← Riverpod state (chat, tasks, projects, memory, settings)
    │   ├── data/
    │   │   └── mock_data.dart  ← Rich mock data for all screens
    │   └── router/
    │       └── app_router.dart ← Custom RouterDelegate (IndexedStack shell)
    └── features/
        ├── shell/
        │   └── app_shell.dart  ← Sidebar + IndexedStack layout
        ├── chat/
        │   ├── screens/chat_screen.dart
        │   └── widgets/
        │       ├── message_bubble.dart  ← Inline markdown, streaming dots
        │       └── chat_input.dart      ← Multi-line input, suggestion chips
        ├── timeline/
        │   └── screens/timeline_screen.dart  ← Task list + step detail panel
        ├── workspace/
        │   └── screens/workspace_screen.dart ← File tree, git status, build log
        ├── memory/
        │   └── screens/memory_screen.dart    ← Memory entries, search, delete
        └── settings/
            └── screens/settings_screen.dart  ← API keys, rules, skills, preferences
```

---

## Dependencies (pubspec.yaml)

| Package | Purpose |
|---------|---------|
| `flutter_riverpod` | State management |
| `riverpod_annotation` | Code-gen annotations |
| `dio` | REST client (wired for backend) |
| `web_socket_channel` | WebSocket streaming (wired for task timeline) |
| `google_fonts` | Inter typeface |
| `flutter_animate` | Micro-animations |
| `intl` | Date/time formatting |
| `timeago` | Relative timestamps |
| `uuid` | ID generation |
| `equatable` | Value equality on models |

---

## What's Next (Phase 5 — Polish)

- [ ] Real backend integration (replace mock providers with API calls to NestJS/FastAPI)
- [ ] WebSocket connection for live task stage streaming
- [ ] App icon and Windows splash screen
- [ ] Loading/error/empty state polish
- [ ] Local secrets vault (Windows DPAPI plugin)
- [ ] Font assets: download GeistMono and add to `assets/fonts/`

---

## Troubleshooting

| Error | Fix |
|-------|-----|
| `flutter: command not found` | Add Flutter's `bin/` directory to your PATH |
| `flutter doctor` shows missing VS Build Tools | Install [Visual Studio 2022](https://visualstudio.microsoft.com/) with "Desktop development with C++" workload |
| Windows build fails with CMake error | Run `flutter doctor --verbose` and follow the Windows prerequisites |
| `pub get` fails with network error | Run `flutter pub get` behind a VPN or set `PUB_HOSTED_URL` if behind a proxy |
