# SSH and Git Bootstrap

## Required SSH inputs

Collect the server IP address or domain, SSH username, SSH port, and a short OpenSSH alias. A remote project path is optional and can be registered or changed later.

Before running `scripts/configure-ssh-key.ps1`:

- Confirm Windows OpenSSH provides `ssh.exe` and `ssh-keygen.exe`.
- Explain that the generated key has no passphrase so unattended Codex SSH sessions can use it. It remains protected by the local Windows account and filesystem permissions. If the user requires a passphrase, stop and design an `ssh-agent` workflow instead.
- Ask the user to verify the server host-key fingerprint against a trusted source when CMD shows the first-connection prompt.
- Use `-PlanOnly` first when reviewing a new or unusual target.

The script refuses an existing alias, reuses only a complete key pair created at its expected path, opens a visible CMD window for password entry, verifies public-key authentication, backs up an existing SSH config, then appends the alias. A failed password or key installation must not cause the skill to request the password in chat.

After success, run `scripts/ssh-preflight.ps1`, verify the reported user, and add the alias to `projects.md`. Add a project row only after an absolute non-root path passes preflight.

## Required Git inputs

Collect the registered SSH alias, absolute project path, Git display name, and Git email. Run `scripts/initialize-remote-git.ps1`; it creates a `main` repository only when the directory is not already a Git repository, and writes `user.name` and `user.email` to that repository's local `.git/config`.

Repository-local identity is the default because one server account can use different names and emails in different repositories. Git resolves identity in this order: repository-local configuration overrides the user's global configuration, which overrides system configuration.

Do not create a baseline commit automatically. First inspect `.gitignore`, candidate file count and size, datasets, weights, archives, environment files, credentials, and other secrets as described in `operations.md`; commit only after explicit authorization.

If Git is missing, stop and report it. Installing Git is a separate package-management action and may require the sudo workflow in `sudo.md`.
