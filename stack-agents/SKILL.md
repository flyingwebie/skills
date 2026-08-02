---
name: stack-agents
description: >
  Tech stack subagents that auto-trigger for TanStack Start, Next.js, Convex,
  Supabase, and Clerk. Enforces best practices, fetches current docs via Context7,
  applies Tailwind v4, shadcn/ui, and psychology-driven UX for frontend
  stacks. Use when user mentions any of these technologies, their APIs, or related
  patterns: TanStack, tanstack, vinxi, createFileRoute, createServerFn, @tanstack/*,
  Next.js, nextjs, App Router, RSC, server components, server actions, next.config,
  Convex, convex, schema.ts,
  mutations, queries, actions, Supabase, supabase, RLS, Edge Functions, supabase-js,
  Clerk, @clerk/*, ClerkProvider, useAuth, clerkMiddleware, shadcn, tailwind, tailwindcss.
  For Expo / React Native, use the separate expo-stack plugin instead.
---

# stack-agents

Tech stack subagents with Context7 docs, psychology-driven UX, and opinionated best practices.

## Agents

| Agent | Triggers | Description |
|-------|----------|-------------|
| `tanstack-start` | TanStack Start, Router, Query, Form, Table, vinxi, createFileRoute, createServerFn, @tanstack/*, file-based routing, server functions, search params, loaders | TanStack Start + shadcn/ui + Tailwind v4 specialist. Use proactively when user works with TanStack Start projects. |
| `nextjs` | Next.js, App Router, RSC, server components, server actions, middleware, next.config, route handlers, metadata API, Suspense, next/image, ISR, SSG, SSR | Next.js 15 App Router + shadcn/ui + Tailwind v4 specialist. Use proactively when user works with Next.js projects. |
| `convex` | Convex, convex/ directory, schema.ts, mutations, queries, actions, internal functions, scheduled functions, crons, file storage, search indexes, vector search, Convex Auth, ConvexHttpClient, @convex-dev/* | Convex backend specialist. Use proactively when user works with Convex projects. |
| `supabase` | Supabase, PostgreSQL via Supabase, RLS, supabase-js, Supabase Auth, Storage, Edge Functions, Realtime, migrations, SQL policies, @supabase/ssr | Supabase platform specialist. Use proactively when user works with Supabase projects. |
| `clerk` | Clerk, @clerk/*, ClerkProvider, SignIn, SignUp, UserButton, useAuth, useUser, currentUser, auth(), clerkMiddleware, sign-in, sign-up, protected route, JWT template, session token | Clerk authentication specialist. Use proactively when user works with Clerk auth. |

## Skills

| Skill | Description |
|-------|-------------|
| `context7-lookup` | Shared Context7 MCP lookup instructions — library IDs, fetch rules, fallback behavior |

See `agents/` directory for full agent instruction files.

## Expo / React Native

Not here. Mobile work is owned by the **`expo-stack`** plugin, which scaffolds a full opinionated stack (Expo Router + Convex + Better Auth + Uniwind + i18n + onboarding) rather than advising on one library. It supersedes the Expo agent that used to live in this plugin, including its NativeWind v5 guidance — that stack now uses Uniwind.
