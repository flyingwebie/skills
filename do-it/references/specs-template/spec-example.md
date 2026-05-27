# {Domain Name}

> One-line domain description. E.g. "Everything related to user authentication, sessions, and identity providers."

## Purpose

One paragraph: what this domain is responsible for, and what it explicitly is NOT responsible for. Helps reviewers decide whether a requirement belongs here or elsewhere.

## Glossary

| Term | Meaning |
|------|---------|
| Session | A signed token + server-side row representing an authenticated user. |
| Provider | An OAuth identity issuer (Google, GitHub, etc.). |
| Account | The persistent user record; one account can have many providers. |

(Optional but useful for non-trivial domains.)

## Requirements

### Requirement: {Capability name}

The system SHALL {one-sentence behavior described in user-facing terms}.

#### Scenario: {Happy path}
GIVEN {precondition}
WHEN {action}
THEN the system SHALL {expected behavior}
AND the system SHALL {additional expected behavior}

#### Scenario: {Edge case}
GIVEN {edge case precondition}
WHEN {action}
THEN the system SHALL {expected behavior}

### Requirement: {Next capability}

The system MUST {behavior}.

#### Scenario: {…}
GIVEN …
WHEN …
THEN …

## Non-functional notes (optional)

Brief notes that affect implementation but don't belong in any one scenario. Examples:
- Performance budgets: P95 < 200ms for the happy path.
- Security baseline: all endpoints require a valid session except the auth endpoints themselves.
- Accessibility: all interactive elements MUST have a visible focus indicator.

## Out of scope

Explicit non-goals for this domain. Helps reviewers reject misplaced requirements.

- {Thing this domain does not do}
- {Thing handled elsewhere — link to other spec}
