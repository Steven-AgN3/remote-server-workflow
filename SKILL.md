---
name: remote-server-workflow
description: Safely configure SSH key connections to Linux servers, access registered remote projects through OpenSSH aliases, initialize repository-local Git identity, and apply Git checkpoint workflows. Use when asked to configure a new server connection, inspect or modify a registered remote project, change its path, add another host, or perform remote Git setup. Do not use for unrelated local-only work.
---

# Remote Server Workflow

Use existing OpenSSH aliases and the mutable registry in `references/projects.md`. Never read, copy, print, transmit, or store SSH private keys, passwords, API keys, tokens, or other secrets in this skill.

## Bootstrap a new server

When the user provides a server address, SSH username, port, and desired alias, read `references/bootstrap.md`. On Windows with OpenSSH available, use `scripts/configure-ssh-key.ps1` to generate and install a dedicated Ed25519 key. The script must open a visible CMD window for the user to enter the server password directly; never request the password in chat.

After key authentication succeeds, register only the SSH alias and expected user in `references/projects.md`. Keep the address, port, and key path in the user's OpenSSH config, not in this skill.

## Initialize remote Git

When the user supplies a Git display name and email and asks to initialize a project, read `references/bootstrap.md` and `references/operations.md`. Use `scripts/initialize-remote-git.ps1` with repository-local identity by default. Initialization does not authorize staging, a baseline commit, pushing, installing Git, or changing global Git identity; handle those as separate requested actions.

## Select and verify the target

1. Read `references/projects.md` to resolve the requested project name to an SSH alias and remote path.
2. If the requested mapping is missing or ambiguous, ask for the intended alias and absolute POSIX path. Do not infer a different server.
3. Run `scripts/ssh-preflight.ps1` before remote work. Verify the reported remote user, host, resolved path, Git state, and tool availability.
4. Stop on a host-key warning, authentication prompt in batch mode, unexpected remote identity, missing directory, path resolving to `/`, or an unregistered alias.

Project paths are deliberately mutable. When the user asks to change one, perform a read-only preflight against the proposed path, then update only the relevant entry in `references/projects.md`. Multiple projects may share one SSH alias.

## Operate safely

- Treat the user's request as the scope boundary. This skill does not grant broader authority.
- Prefer read-only inspection first. Resolve the exact remote path before any write.
- Read `references/operations.md` before changing remote files, initializing Git, committing, restoring, deploying, or deleting anything.
- Preserve unrelated and pre-existing changes. Never mix them into an automatic commit.
- Do not run destructive Git or filesystem commands without explicit authorization for the exact target.
- Use the SSH alias instead of embedding the server address, port, key path, or credentials in commands or project files.
- Keep generated logs and command output free of secrets.

## Handle privilege boundaries

Read `references/sudo.md` whenever a command might need elevated privileges. Prefer user-level installation and configuration. Codex/app approval and Ubuntu `sudo` authentication are separate security layers; neither substitutes for the other.

If privilege becomes necessary mid-task, stop before the privileged command and report the exact command, reason, target, and expected impact. Never guess, cache, pipe, or request a password in chat.

## Extend the workflow

Add new project mappings to `references/projects.md`, connection and initialization guidance to `references/bootstrap.md`, operational policies to `references/operations.md`, privilege guidance to `references/sudo.md`, and deterministic reusable checks to `scripts/`. Keep optional procedures in separate reference files so the core instructions remain small and stable.
