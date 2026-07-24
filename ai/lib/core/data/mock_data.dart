import '../models/models.dart';
import 'package:uuid/uuid.dart';

final _uuid = Uuid();

// ─── Mock Projects ────────────────────────────────────────────────────────────

final mockProjects = [
  Project(
    id: 'proj-1',
    name: 'E-commerce Platform',
    workspacePath: r'C:\Dev\ecommerce-app',
    gitRemote: 'github.com/user/ecommerce-app',
    createdAt: DateTime.now().subtract(const Duration(days: 14)),
    taskCount: 23,
    lastActivity: '2 hours ago',
  ),
  Project(
    id: 'proj-2',
    name: 'Landing Page Redesign',
    workspacePath: r'C:\Dev\landing-page',
    createdAt: DateTime.now().subtract(const Duration(days: 5)),
    taskCount: 8,
    lastActivity: '1 day ago',
  ),
  Project(
    id: 'proj-3',
    name: 'Data Pipeline Scripts',
    workspacePath: r'C:\Dev\data-pipeline',
    gitRemote: 'github.com/user/data-pipeline',
    createdAt: DateTime.now().subtract(const Duration(days: 30)),
    taskCount: 41,
    lastActivity: '3 days ago',
  ),
];

// ─── Mock Tasks ───────────────────────────────────────────────────────────────

final mockTasks = [
  Task(
    id: 'task-1',
    projectId: 'proj-1',
    requestText: 'Fix the TypeScript build errors in the checkout module',
    status: TaskStatus.done,
    domain: 'coding',
    createdAt: DateTime.now().subtract(const Duration(hours: 2)),
    completedAt: DateTime.now().subtract(const Duration(hours: 1, minutes: 48)),
    steps: [
      TaskStep(
        id: 'step-1-1',
        skillName: 'coding.context',
        description: 'Gather workspace context — package.json, tsconfig, src/checkout/**',
        verdict: VerificationVerdict.pass,
        duration: const Duration(seconds: 2),
      ),
      TaskStep(
        id: 'step-1-2',
        skillName: 'coding.fix-project',
        description: 'Run tsc --noEmit to identify all errors',
        verdict: VerificationVerdict.pass,
        evidence: '14 errors found across 3 files',
        duration: const Duration(seconds: 4),
      ),
      TaskStep(
        id: 'step-1-3',
        skillName: 'coding.fix-project',
        description: 'Apply type fixes — CheckoutItem interface, CartState union type',
        verdict: VerificationVerdict.pass,
        evidence: 'Files edited: checkout.types.ts, useCart.ts, CartPage.tsx',
        duration: const Duration(seconds: 18),
      ),
      TaskStep(
        id: 'step-1-4',
        skillName: 'coding.verify-build',
        description: 'Re-run tsc — verify 0 errors',
        verdict: VerificationVerdict.pass,
        evidence: 'Exit code 0, 0 errors',
        duration: const Duration(seconds: 5),
      ),
      TaskStep(
        id: 'step-1-5',
        skillName: 'git.commit',
        description: 'Commit: "fix: resolve checkout module TypeScript errors"',
        verdict: VerificationVerdict.pass,
        duration: const Duration(seconds: 1),
      ),
    ],
  ),
  Task(
    id: 'task-2',
    projectId: 'proj-1',
    requestText: 'Add dark mode toggle to the settings page',
    status: TaskStatus.execute,
    domain: 'coding',
    createdAt: DateTime.now().subtract(const Duration(minutes: 15)),
    steps: [
      TaskStep(
        id: 'step-2-1',
        skillName: 'coding.context',
        description: 'Gather workspace context',
        verdict: VerificationVerdict.pass,
        duration: const Duration(seconds: 3),
      ),
      TaskStep(
        id: 'step-2-2',
        skillName: 'coding.fix-project',
        description: 'Implement ThemeContext and toggle component',
        verdict: VerificationVerdict.pending,
      ),
    ],
  ),
  Task(
    id: 'task-3',
    projectId: 'proj-2',
    requestText: 'Generate hero section from the brand document',
    status: TaskStatus.done,
    domain: 'website',
    createdAt: DateTime.now().subtract(const Duration(days: 1)),
    completedAt: DateTime.now().subtract(const Duration(hours: 22)),
    steps: [
      TaskStep(
        id: 'step-3-1',
        skillName: 'website.brand-extract',
        description: 'Extract colors, fonts, voice from brand doc',
        verdict: VerificationVerdict.pass,
        duration: const Duration(seconds: 7),
      ),
      TaskStep(
        id: 'step-3-2',
        skillName: 'website.scaffold',
        description: 'Generate hero section HTML/CSS',
        verdict: VerificationVerdict.pass,
        duration: const Duration(seconds: 22),
      ),
      TaskStep(
        id: 'step-3-3',
        skillName: 'browser.screenshot-verify',
        description: 'Screenshot → visual match against brand intent',
        verdict: VerificationVerdict.pass,
        evidence: 'Visual similarity score 94% — PASS',
        duration: const Duration(seconds: 11),
      ),
    ],
  ),
  Task(
    id: 'task-4',
    projectId: 'proj-3',
    requestText: 'Optimize the ETL pipeline — it is timing out on large datasets',
    status: TaskStatus.failed,
    domain: 'coding',
    createdAt: DateTime.now().subtract(const Duration(days: 3)),
    completedAt: DateTime.now().subtract(const Duration(days: 3)),
    steps: [
      TaskStep(
        id: 'step-4-1',
        skillName: 'coding.context',
        description: 'Profile pipeline execution',
        verdict: VerificationVerdict.pass,
        duration: const Duration(seconds: 6),
      ),
      TaskStep(
        id: 'step-4-2',
        skillName: 'coding.fix-project',
        description: 'Apply batch chunking and async I/O',
        verdict: VerificationVerdict.fail,
        evidence: 'Test still times out at 30s on 10k row dataset',
        retryCount: 2,
        duration: const Duration(seconds: 45),
      ),
    ],
  ),
];

// ─── Mock Chat Messages ───────────────────────────────────────────────────────

final mockMessages = [
  ChatMessage(
    id: 'm-1',
    role: MessageRole.assistant,
    content:
        '👋 Hi! I\'m Anant, your AI operating layer.\n\nI can help you with:\n• **Coding** — fix bugs, refactor, add features, run tests\n• **Windows automation** — file management, app control, Git ops\n• **Browser automation** — navigate, scrape, fill forms, verify UIs\n• **Website generation** — doc-to-site in minutes\n\nWhat would you like to accomplish?',
    timestamp: DateTime.now().subtract(const Duration(minutes: 20)),
  ),
  ChatMessage(
    id: 'm-2',
    role: MessageRole.user,
    content: 'Fix the TypeScript build errors in the checkout module',
    timestamp: DateTime.now().subtract(const Duration(hours: 2)),
    taskId: 'task-1',
  ),
  ChatMessage(
    id: 'm-3',
    role: MessageRole.assistant,
    content:
        '**Understood.** I\'ll fix the TypeScript build errors in your checkout module.\n\n**Plan:**\n1. Gather workspace context (package.json, tsconfig, checkout src)\n2. Run `tsc --noEmit` to enumerate all errors\n3. Apply type fixes across affected files\n4. Re-verify build exits with code 0\n5. Commit with descriptive message\n\nStarting now — follow progress in the Timeline ↗',
    timestamp: DateTime.now().subtract(const Duration(hours: 2)),
    taskId: 'task-1',
  ),
  ChatMessage(
    id: 'm-4',
    role: MessageRole.assistant,
    content:
        '✅ **Task complete.** Fixed 14 TypeScript errors across 3 files:\n\n- `checkout.types.ts` — added `CheckoutItem` interface\n- `useCart.ts` — fixed `CartState` union type narrowing\n- `CartPage.tsx` — resolved 11 implicit `any` errors\n\nBuild passes with **0 errors**. Changes committed: `fix: resolve checkout module TypeScript errors`',
    timestamp: DateTime.now().subtract(const Duration(hours: 1, minutes: 48)),
    taskId: 'task-1',
  ),
];

// ─── Mock Memory Entries ──────────────────────────────────────────────────────

final mockMemoryEntries = [
  MemoryEntry(
    id: 'mem-1',
    summary:
        'E-commerce project uses TypeScript strict mode with a custom ESLint config. Main packages: React 18, Zustand for state, TanStack Query for data fetching. Build tool: Vite.',
    projectId: 'proj-1',
    sourceTaskId: 'task-1',
    createdAt: DateTime.now().subtract(const Duration(days: 2)),
    lastReferencedAt: DateTime.now().subtract(const Duration(hours: 2)),
    tags: ['typescript', 'react', 'toolchain'],
    relevanceScore: 0.97,
  ),
  MemoryEntry(
    id: 'mem-2',
    summary:
        'User prefers atomic commits with conventional commit format. Never squash without asking. Always run tests before committing.',
    projectId: null,
    createdAt: DateTime.now().subtract(const Duration(days: 10)),
    lastReferencedAt: DateTime.now().subtract(const Duration(days: 1)),
    tags: ['git', 'preferences'],
    relevanceScore: 0.92,
  ),
  MemoryEntry(
    id: 'mem-3',
    summary:
        'Landing page brand: primary color #6D28D9, font Satoshi, tone "confident but approachable". Avoid stock photography — prefer illustrations.',
    projectId: 'proj-2',
    sourceTaskId: 'task-3',
    createdAt: DateTime.now().subtract(const Duration(days: 5)),
    lastReferencedAt: DateTime.now().subtract(const Duration(hours: 22)),
    tags: ['brand', 'design', 'website'],
    relevanceScore: 0.88,
  ),
  MemoryEntry(
    id: 'mem-4',
    summary:
        'Data pipeline uses Pandas with chunked CSV reads. Main bottleneck is row-by-row validation — should batch validate with vectorized ops.',
    projectId: 'proj-3',
    sourceTaskId: 'task-4',
    createdAt: DateTime.now().subtract(const Duration(days: 3)),
    lastReferencedAt: DateTime.now().subtract(const Duration(days: 3)),
    tags: ['python', 'performance', 'etl'],
    relevanceScore: 0.75,
  ),
];

// ─── Mock Rules ───────────────────────────────────────────────────────────────

final mockRules = [
  Rule(
    id: 'rule-1',
    name: 'Auto-export Figma assets',
    description: 'When a .psd or .fig file appears in /assets/design, run asset-export skill',
    trigger: RuleTrigger.folderWatch,
    triggerPattern: r'C:\Dev\**\assets\design\*.{psd,fig}',
    action: 'skills.asset-export',
    priority: 1,
    enabled: true,
    matchCount: 7,
  ),
  Rule(
    id: 'rule-2',
    name: 'Figma link paste → import',
    description: 'When clipboard contains a figma.com URL, run design-import skill',
    trigger: RuleTrigger.clipboardContent,
    triggerPattern: 'figma.com/*',
    action: 'skills.design-import',
    priority: 2,
    enabled: true,
    matchCount: 3,
  ),
  Rule(
    id: 'rule-3',
    name: 'Daily git status report',
    description: 'Every morning at 9am, generate a summary of uncommitted changes across all projects',
    trigger: RuleTrigger.scheduled,
    triggerPattern: '0 9 * * 1-5',
    action: 'skills.git.daily-report',
    priority: 5,
    enabled: false,
    matchCount: 0,
  ),
];

// ─── Mock Skills ──────────────────────────────────────────────────────────────

final mockSkills = [
  Skill(
    id: 'skill-1',
    name: 'coding.fix-project',
    version: '1.3.2',
    description: 'Read workspace, identify build/lint/test failures, apply targeted fixes, verify exit code',
    permissions: ['fs.read', 'fs.write', 'terminal.exec'],
    tools: ['filesystem', 'terminal'],
    domain: 'coding',
    usageCount: 47,
  ),
  Skill(
    id: 'skill-2',
    name: 'browser.screenshot-verify',
    version: '1.0.5',
    description: 'Launch isolated browser, navigate to URL, screenshot, compare against visual intent via vision model',
    permissions: ['browser.launch', 'network.external'],
    tools: ['playwright'],
    domain: 'browser',
    usageCount: 12,
  ),
  Skill(
    id: 'skill-3',
    name: 'website.scaffold',
    version: '2.1.0',
    description: 'Extract brand from doc, generate HTML/CSS/JS scaffold, build and verify',
    permissions: ['fs.read', 'fs.write', 'terminal.exec', 'browser.launch'],
    tools: ['filesystem', 'terminal', 'playwright'],
    domain: 'website',
    usageCount: 8,
  ),
  Skill(
    id: 'skill-4',
    name: 'git.commit',
    version: '1.0.3',
    description: 'Stage files, generate conventional commit message, create commit',
    permissions: ['fs.read', 'terminal.exec'],
    tools: ['git'],
    domain: 'windows',
    usageCount: 62,
  ),
  Skill(
    id: 'skill-5',
    name: 'windows.launch-app',
    version: '1.0.1',
    description: 'Launch a Windows application by name or path, optionally focus its window',
    permissions: ['process.launch', 'window.focus'],
    tools: ['win32-bridge'],
    domain: 'windows',
    usageCount: 19,
    enabled: false,
  ),
];

// ─── Mock API Keys ────────────────────────────────────────────────────────────

final mockApiKeys = [
  ApiKeyEntry(
    id: 'key-anthropic',
    provider: 'Anthropic',
    providerKey: 'anthropic',
    logoLabel: 'ANT',
    models: const [
      ApiModelVariant(
        id: 'claude-sonnet-4-5',
        displayName: 'Claude Sonnet 4.5',
        role: 'Planning · Coding (Primary)',
        isPrimary: true,
      ),
      ApiModelVariant(
        id: 'claude-opus-4',
        displayName: 'Claude Opus 4',
        role: 'Complex Reasoning',
      ),
      ApiModelVariant(
        id: 'claude-haiku-3-5',
        displayName: 'Claude Haiku 3.5',
        role: 'Intent Classification (Fast)',
      ),
    ],
    configured: true,
    maskedKey: 'sk-ant-api03-••••••••••••••••••••••Xm5A',
    lastUsed: DateTime.now().subtract(const Duration(hours: 2)),
  ),
  ApiKeyEntry(
    id: 'key-openai',
    provider: 'OpenAI',
    providerKey: 'openai',
    logoLabel: 'OAI',
    models: const [
      ApiModelVariant(
        id: 'gpt-4o',
        displayName: 'GPT-4o',
        role: 'Coding Fallback · Vision',
        isPrimary: true,
      ),
      ApiModelVariant(
        id: 'gpt-4o-mini',
        displayName: 'GPT-4o Mini',
        role: 'Intent Classification',
      ),
      ApiModelVariant(
        id: 'o3',
        displayName: 'o3',
        role: 'Deep Reasoning',
      ),
    ],
    configured: true,
    maskedKey: 'sk-proj-••••••••••••••••••••••••••T3BlbkFJ',
    lastUsed: DateTime.now().subtract(const Duration(days: 5)),
  ),
  ApiKeyEntry(
    id: 'key-google',
    provider: 'Google (Gemini)',
    providerKey: 'google',
    logoLabel: 'GGL',
    models: const [
      ApiModelVariant(
        id: 'gemini-2-5-pro',
        displayName: 'Gemini 2.5 Pro',
        role: 'Long-Context Summarization (Primary)',
        isPrimary: true,
      ),
      ApiModelVariant(
        id: 'gemini-2-5-flash',
        displayName: 'Gemini 2.5 Flash',
        role: 'Fast Inference · Embeddings',
      ),
      ApiModelVariant(
        id: 'gemini-2-0-flash',
        displayName: 'Gemini 2.0 Flash',
        role: 'Vision Verification',
      ),
    ],
    configured: false,
  ),
  ApiKeyEntry(
    id: 'key-openrouter',
    provider: 'OpenRouter',
    providerKey: 'openrouter',
    logoLabel: 'OR',
    models: const [
      ApiModelVariant(
        id: 'openrouter/auto',
        displayName: 'Auto (Best Match)',
        role: 'Automatic routing to best model',
        isPrimary: true,
      ),
      ApiModelVariant(
        id: 'meta-llama/llama-3.3-70b-instruct',
        displayName: 'Llama 3.3 70B',
        role: 'Open-source coding fallback',
      ),
      ApiModelVariant(
        id: 'deepseek/deepseek-r1',
        displayName: 'DeepSeek R1',
        role: 'Reasoning tasks',
      ),
    ],
    configured: false,
  ),
  ApiKeyEntry(
    id: 'key-mistral',
    provider: 'Mistral AI',
    providerKey: 'mistral',
    logoLabel: 'MST',
    models: const [
      ApiModelVariant(
        id: 'mistral-large-latest',
        displayName: 'Mistral Large',
        role: 'Planning · Code (EU-hosted)',
        isPrimary: true,
      ),
      ApiModelVariant(
        id: 'mistral-small-latest',
        displayName: 'Mistral Small',
        role: 'Fast classification',
      ),
    ],
    configured: false,
  ),
  ApiKeyEntry(
    id: 'key-groq',
    provider: 'Groq',
    providerKey: 'groq',
    logoLabel: 'GRQ',
    models: const [
      ApiModelVariant(
        id: 'llama-3.3-70b-versatile',
        displayName: 'Llama 3.3 70B',
        role: 'Ultra-fast intent classification',
        isPrimary: true,
      ),
      ApiModelVariant(
        id: 'moonshotai/kimi-k2-instruct',
        displayName: 'Kimi K2',
        role: 'Coding tasks',
      ),
    ],
    configured: false,
  ),
];
