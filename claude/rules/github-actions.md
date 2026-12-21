---
paths:
  - "**/.github/workflows/*.{yml,yaml}"
  - "**/action.{yml,yaml}"
---

# GitHub Actions rules

Applies when writing or editing workflows and composite actions. A workflow runs with repo tokens, so a loose one is a supply chain hole.

- Pin every third-party action to a full commit SHA with the version as a comment: `uses: actions/checkout@<sha> # v7.0.1`. A tag can be moved to other code, a SHA can't
- Every `actions/checkout` gets `persist-credentials: false`, unless a later step really pushes with that token
- Set `permissions:` at the workflow level to the minimum (usually `contents: read`) and widen it per job only where needed
- `id-token: write` only in the job that publishes, and that job installs no dependencies and uses no cache: anything running there can publish
- Never interpolate `${{ github.event.* }}`, `${{ github.head_ref }}` or other attacker-controlled values into `run:`. Pass them through `env:` and quote the variable
- No `pull_request_target` or `workflow_run` that checks out or runs the PR's code
- After each change run `zizmor --offline .github/workflows` (or the edited file) and fix every finding before calling it done. A finding you think is wrong: tell me why, don't suppress it
