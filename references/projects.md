# Remote Project Registry

This registry is configuration, not a permanent binding. Update it after a user-requested path change passes the read-only preflight.

Do not store IP addresses, ports, key paths, passwords, tokens, or private-key material here. Connection details belong in the user's OpenSSH config.

## Registered hosts

| SSH alias | Expected user | Purpose |
| --- | --- | --- |

## Registered projects

| Project name | SSH alias | Remote path | Git notes |
| --- | --- | --- | --- |

## Update rules

- Accept only an absolute POSIX path. Reject `/`, blank paths, control characters, and paths that do not resolve to a directory.
- Validate the SSH alias, expected user, and proposed path with `scripts/ssh-preflight.ps1` before updating this file.
- Replace an old path when the user changes a project location. Keep an old entry only if it remains a separately intended project.
- Add a new row for each additional project. Multiple projects may use the same host alias.
- Register a new host only after the user has configured and tested its OpenSSH alias.
- After `configure-ssh-key.ps1` succeeds, store only the alias and expected user here; connection details remain in OpenSSH config.
- Do not silently change the expected user or redirect a project to another host.
