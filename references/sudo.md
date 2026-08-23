# Sudo and Approval Model

There are two independent security layers:

1. A Codex/app approval authorizes a local tool or network action. It does not make the remote Linux user root.
2. Ubuntu `sudo` applies the server's own policy and may require the remote account password.

## Default behavior

- Prefer operations that work as the registered remote user, including user-local installs under the home directory.
- Check capability non-interactively with `sudo -n true`. A failure usually means authentication or authorization is required; do not retry with a guessed password.
- Never ask the user to paste a password into chat, and never place a password in a script, environment variable, command argument, file, `sshpass`, pipe, or log.

## One-off privileged operation

Before sudo, show the user the exact reviewed command, its purpose, target, and impact. The safe interactive pattern is for the user to open a local PowerShell window and run:

```powershell
ssh -t <registered-alias> "sudo <exact-reviewed-command>"
```

The user types the server password directly into the SSH terminal prompt. The password is handled by the remote terminal and is not sent through chat or stored by this skill. Afterward, verify the result with a non-privileged read-only command where possible.

Do not assume a `sudo -v` authentication cache will carry across separate SSH sessions; server and TTY policies vary.

## Repeated administration

If the same narrow administrative action is genuinely recurring, a server administrator may create a tightly scoped rule in `/etc/sudoers.d/` for only the required executable and fixed arguments where practical. Review it separately and validate it with `visudo -cf`.

Never create or recommend a blanket rule such as `<remote-user> ALL=(ALL) NOPASSWD: ALL`. This skill must not edit sudoers automatically or broaden privileges without a separate, explicit request and review.
