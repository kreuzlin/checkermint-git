# 0003: Forgejo is the workshop, Checkermint the place for submissions

- Status: accepted
- Date: 2026-11-29

## Context

Checkermint already handles tasks, submissions, reviews with stars and
feedback, points, levels and badges. A Git server could also host
submissions (e.g. a link to a commit), which would mix two places and two
sets of permissions.

## Decision

- **Forgejo is the workshop for code**: children download examples
  (repository `VRoboT/beispiele`), keep their own programs in their own
  repository and save versions.
- **Checkermint is the place for tasks, submission and review.** What a
  child wants reviewed is uploaded to Checkermint as a file, as before.
- Nothing in Checkermint changes for Forgejo: no shared accounts, no
  submission by link, no integration. The only shared parts are the server
  and the Caddy (ADR 0001).

## Consequences

- Two separate accounts per child (Checkermint and Forgejo); the Forgejo
  username is the Checkermint nickname to keep it simple.
- Reviews keep working without Forgejo; Forgejo can be stopped or removed
  without touching Checkermint's data.
- Shared accounts or submission by link would be a new decision (new ADR in
  both repositories).
