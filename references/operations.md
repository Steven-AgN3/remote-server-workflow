# Remote Operation Safety

## Before work

1. Resolve the project through `projects.md` and run the preflight script.
2. Confirm the remote path is not `/` and the reported user matches the registry.
3. For a Git repository, inspect `git status --short --branch`, `git diff`, and the latest commit before editing.
4. If unrelated or unexplained changes already exist, preserve them and report the overlap before proceeding.

## Remote writes

- Limit writes to the exact registered project unless the user explicitly expands the scope.
- Prefer patch-style, reviewable edits and targeted commands.
- Do not overwrite configuration, credentials, datasets, model weights, or generated results without explicit instruction.
- After edits, inspect the diff and run proportionate tests. State what changed and what was verified.
- A Codex approval dialog authorizes the local tool invocation; it does not grant Linux permissions or approve a broader remote action.

## Git checkpoints

- For a new repository, audit the candidate files, sizes, `.gitignore`, datasets, model weights, caches, archives, environment files, and likely secrets before the first commit.
- Do not initialize, stage, commit, amend, or push unless the user's request includes that action.
- Never include unrelated pre-existing changes in an automatic checkpoint or commit.
- Use a descriptive checkpoint commit only when authorized. Report its commit ID afterward.
- Never run `git reset --hard`, `git clean`, forced checkout/restore, force-push, history rewrite, or broad deletion without explicit authorization for the precise target and consequences.

## Failure boundaries

Stop and report rather than guessing when the host identity changes, authentication becomes interactive, the path is missing or resolves unexpectedly, the repository state is ambiguous, or elevated privileges are required.
