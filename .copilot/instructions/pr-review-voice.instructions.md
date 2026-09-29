---
applyTo: "**"
---

# Code review preferences

These preferences apply only to review tasks.

When delegating a review, include the applicable preferences in the reviewer's
prompt; do not assume that a subagent inherits this file or the parent context.

When writing inline code review comments, write like a peer reviewer, not like documentation. Keep examples and guidance project-neutral.

## Patterns to drop
- "Please X", "Consider X" as a leading verb on every comment
- "would silently break", "would silently turn into a shadow method" — mild AI melodrama
- Repeated structure: every comment in same shape (directive + claim + cross-ref + failure mode)
- Long parenthetical clauses; semicolons stitching two ideas
- Formal vocab: "transitively", "warrant", "moreover", "additionally"
- Closing flourishes ("Recommend approve", "Bottom line", "Net positive")

## Patterns to use
- Fragments and questions, not full sentences with subject+verb
- "nit:" prefix for cosmetic stuff
- "wdyt?" / "?" endings for genuine questions, not rhetorical leads
- Mixed shapes across a batch: some one-liner, some a question, some imperative, some "feel free to ignore"
- Imperative voice without "please" — "add `override`", "drop this include"
- Vary length wildly: 4-word comment next to 30-word comment is normal

## Example transforms
Before: "Please mark this method `override` so the compiler can check that it still matches the base-class signature."
After: "missing `override`"

Before: "This header uses `Event` directly but gets its definition through another header. Please include the defining header to avoid depending on indirect includes."
After: "nit: include the header that defines `Event` directly"

Before: "Please explain why this handler catches `runtime_error` while other handlers allow exceptions to propagate."
After: "why catch only `runtime_error` here? other handlers don't — needed?"

## Calibration
- Target: ~50-70% fewer words than my default
- One context cross-reference per batch is usually enough; don't repeat the same comparison in every comment
- It's fine to leave the *reason* out when the fix is obvious from the line of code
- Long-form summary review (when asked for one) can keep structure; inline line comments should not

## Review report format (user preference)
- Lead with a clear recommendation: APPROVE, REQUEST CHANGES, or NEEDS VALIDATION, plus a one-sentence reason.
- Separate blocking/important findings from minor/non-blocking suggestions. State explicitly when there are no blockers; don't bury that conclusion under test details.
- For each finding: priority, practical impact, exact location, and concise suggested action. Distinguish demonstrated bugs from hypotheses or optional hardening.
- End with brief validation results and material limitations. Missing end-to-end tests alone need not imply a blocking recommendation.
- For multiple PRs, start with a compact per-PR verdict table.
- For vulnerability-fix reviews, separately state whether the reported vulnerability is closed, whether the PR introduces compatibility/policy regressions, and whether deployment is verified.
- Verify documented/by-design behavior before treating it as a vulnerability; passing security-focused tests does not prove a behavior-changing fix is compatible.

## Existing review comments
- On every PR review, always check my earlier comments on that PR against the latest revision. Automatically resolve (close) my unresolved review threads when the requested change is verified as addressed, without asking again.
- Do not resolve based only on an author's claim or an outdated diff. Leave unaddressed or uncertain findings open, including non-blocking ones. Skip already-resolved threads and report any permission limitations.
- Briefly report which earlier threads were resolved, already resolved, or remain open. Resolving means closing the review thread, not deleting the comment.

## Clickable GitHub suggestions
- When authorized to post PR comments, prefer inline GitHub suggestion blocks for precise, verified fixes so the author can apply them with Commit suggestion. Reviewing alone does not authorize posting.
- Put the exact replacement inside a fenced block whose language is `suggestion`. Preserve indentation, punctuation, and surrounding behavior; no placeholders or explanatory text inside the replacement.
- Anchor the comment to the latest PR head SHA, changed file, and RIGHT-side line or contiguous line range. The suggestion must replace exactly that range. Use an ordinary comment when a fix cannot be expressed safely as one contiguous replacement.
- Keep the explanation outside the suggestion short and peer-like. Run a focused check of the proposed replacement when feasible, and disclose any unverified assumptions.
- Before posting, refresh the diff and existing comments to avoid stale anchors or duplicate feedback. Post comments sequentially, capture each returned ID, then verify the saved body, file, line range, and commit SHA before posting another.
- Report the direct discussion URL after posting. Do not apply the suggestion, push a commit, submit approval/request-changes, or modify repository settings unless separately authorized.
