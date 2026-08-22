# The OpenSpec Model (as adopted by Do-it)

Do-it's source-of-truth model is borrowed from [Fission-AI/OpenSpec](https://github.com/Fission-AI/OpenSpec). Two areas, one merge operation.

## The two areas

```
.do-it/specs/     SOURCE OF TRUTH. What the system currently does.
.do-it/changes/   PROPOSALS. What we want to change about it.
```

- **You never edit `specs/` directly.** Specs are a consequence of merged changes.
- **You always work in `changes/<id>/`.** When the change passes its review, the loop archives it and merges its delta into `specs/`.

## Spec file format

Every `.do-it/specs/<domain>/spec.md` uses this structure:

```markdown
# {Domain Name}

## Purpose
One paragraph: what this domain is responsible for.

## Requirements

### Requirement: User authentication
The system SHALL allow users to authenticate with email and password.

#### Scenario: Successful login
GIVEN a registered user with credentials (email, password)
WHEN they submit a valid email + password combination
THEN the system SHALL issue a session token
AND the system SHALL redirect to the user's home dashboard

#### Scenario: Invalid credentials
GIVEN an unregistered email or wrong password
WHEN authentication is attempted
THEN the system SHALL return a 401 status code
AND the system SHOULD display "Invalid email or password" without revealing which field was wrong

### Requirement: Password reset
The system SHALL provide a password reset flow accessible from the login page.
…
```

**Conventions:**
- Every `### Requirement:` heading describes one capability in user-facing terms.
- The line below it uses **RFC 2119 keywords**: SHALL / MUST / SHOULD / MAY.
- Every requirement has at least one `#### Scenario:` in GIVEN / WHEN / THEN form.
- **No implementation details in spec.md.** If the implementation can change without changing externally visible behavior, it does NOT belong in the spec. (Library choice, internal class names, algorithm details → goes in the change's `design.md`, not `spec.md`.)

## Change folder format

Every proposal lives under `.do-it/changes/<YYYY-MM-DD-change-id>/`:

```
.do-it/changes/2026-05-26-add-oauth/
├── proposal.md              Why & scope
├── design.md                Technical approach (implementation choices)
├── tasks.md                 TDD checklist
└── specs/                   Delta — applied to specs/ on archive
    └── auth/
        └── spec.md          With ## ADDED / ## MODIFIED / ## REMOVED sections
```

### proposal.md

```markdown
# Add OAuth providers

## Why
Users have asked for Google/GitHub sign-in. Reduces friction at signup.

## Scope
- Add Google and GitHub OAuth providers
- Keep email/password as a fallback
- Migrate existing accounts on first OAuth login by email match

## Out of scope
- Apple Sign-In (deferred to v1.1)
- Account linking UI (a separate change later)

## Acceptance
- New user can sign up via Google
- New user can sign up via GitHub
- Existing user (email/password) is linked on first OAuth sign-in with matching email
- Email/password login still works
```

### design.md

```markdown
# Design: OAuth providers

## Approach
Use Auth.js v5 OAuth providers. No custom flow code — let Auth.js handle the redirect dance.

## Files touched
- `src/auth.ts` — add Google + GitHub provider config
- `src/lib/account-linking.ts` (new) — link logic
- `src/db/schema.ts` — add `provider` and `provider_account_id` columns
- `migrations/` — add migration

## Dependencies
- `@auth/core` ^0.30
- Google Cloud project (env GOOGLE_CLIENT_ID, GOOGLE_CLIENT_SECRET)
- GitHub OAuth app (env GITHUB_CLIENT_ID, GITHUB_CLIENT_SECRET)

## Rejected alternatives
- Build OAuth from scratch — too much surface area for a v1.
- Use Clerk — overkill, and we already have Auth.js.
```

### tasks.md

```markdown
# Tasks: OAuth providers

- [ ] T1: Add migration for `provider`, `provider_account_id`. Write failing test that asserts new columns exist.
- [ ] T2: Configure Google provider in `src/auth.ts`. Failing test: redirect URL matches expected.
- [ ] T3: Configure GitHub provider. Failing test as above.
- [ ] T4: Implement `linkAccount(email, providerAccount)`. Failing test for new user + existing user + conflict cases.
- [ ] T5: Wire UI buttons on login page. Failing test for visibility + click handler.
- [ ] T6: End-to-end smoke test on staging.
```

### specs/<domain>/spec.md — the delta

```markdown
# Auth (delta)

## ADDED Requirements

### Requirement: OAuth sign-in (Google)
The system SHALL allow users to sign in with Google OAuth.

#### Scenario: New Google user
GIVEN no existing account
WHEN user clicks "Sign in with Google" and approves
THEN the system SHALL create a new account and issue a session token

#### Scenario: Existing user linking
GIVEN an existing account with matching email
WHEN user signs in with Google for the first time
THEN the system SHALL link the Google account to the existing user

### Requirement: OAuth sign-in (GitHub)
The system SHALL allow users to sign in with GitHub OAuth.
… (scenarios)

## MODIFIED Requirements

### Requirement: User authentication
The system SHALL allow users to authenticate with email/password OR a supported OAuth provider.

#### Scenario: Successful login (email/password)
(unchanged — listed here so the merge replaces the whole requirement block)

## REMOVED Requirements

(none in this change)
```

## The three delta operations

When the loop archives a change, it merges that change's `specs/` delta into `.do-it/specs/`:

| Section | Behavior on archive |
|---|---|
| `## ADDED Requirements` | Appended to the target spec |
| `## MODIFIED Requirements` | Replaces the matching requirement in the target spec (matched by `### Requirement:` heading) |
| `## REMOVED Requirements` | Deletes the matching requirement from the target spec |

After merge, the change folder moves to `.do-it/changes/archive/<YYYY-MM-DD-change-id>/`. The full proposal, design, tasks, and delta are preserved — never deleted.

## Lite vs Full

**Lite spec** (default for most changes): proposal.md + tasks.md + specs/delta.md. Skip design.md.

**Full spec** (for cross-team, API/contract, migrations, security): add design.md. Use when the implementation approach itself is a decision that needs review.

The change folder doesn't need all four files. `/do-it:build` figures out the right ones to create from the proposal.

## When you query Do-it about "what does this system do?"

The answer: read `.do-it/specs/`. Only the specs carry authority. Do not read the changes. Those are proposals in flight.

When you query "what's currently in progress?", answer is: list `.do-it/changes/` (excluding archive). Each folder is one open change.

When you query "what did we ship recently?", read `.do-it/changes/archive/` chronologically.
