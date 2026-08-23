# Remote Server Workflow Skill

[中文](#中文说明) | [English](#english)

## 中文说明

### 功能简介

这是一个面向 Codex 的可复用 Skill，用于在 Windows 上安全地配置 Linux 服务器 SSH 密钥连接、管理远程项目路径、初始化仓库级 Git 身份，并在远程修改代码时遵循可审查的 Git 检查点与权限规则。

主要功能：

- 根据服务器地址、SSH 用户名、端口和别名生成独立的 Ed25519 密钥。
- 在可见的 CMD 窗口中让用户直接输入服务器密码，密码不会进入聊天、脚本或日志。
- 安装公钥并验证密钥登录成功后，备份和更新 Windows OpenSSH 配置。
- 使用可修改的项目注册表管理多个服务器和多个远程项目。
- 对连接、远程用户、项目路径、Git 状态、Codex CLI 和 sudo 能力执行只读预检。
- 在指定项目中初始化 `main` 分支，并默认使用仓库级 `user.name` 和 `user.email`。
- 在创建基线提交前检查 `.gitignore`、文件数量与体积、数据集、模型权重和敏感文件。
- 区分 Codex 操作审批与 Linux `sudo` 认证，禁止在聊天或脚本中保存密码。

### 系统要求

本发行版目前主要支持：

- Windows 10 或 Windows 11
- PowerShell 7 或 Windows PowerShell 5.1
- Windows OpenSSH Client（包含 `ssh.exe` 和 `ssh-keygen.exe`）
- 可通过 SSH 访问的 Linux 服务器
- 首次安装公钥时，服务器需允许密码或 keyboard-interactive 认证
- 远程 Git 初始化需要服务器已安装 Git
- 远程脚本需要常见 Linux 工具：`bash`、`base64` 和 `realpath`

### 安装

把整个 `remote-server-workflow` 文件夹复制到当前 Windows 用户的个人 Skills 目录：

```powershell
New-Item -ItemType Directory -Path "$env:USERPROFILE\.agents\skills" -Force
Copy-Item -LiteralPath "D:\Downloads\remote-server-workflow" `
  -Destination "$env:USERPROFILE\.agents\skills\remote-server-workflow" `
  -Recurse
```

最终应存在：

```text
C:\Users\<你的用户名>\.agents\skills\remote-server-workflow\SKILL.md
```

Codex 通常会自动检测新 Skill；若未显示，请重启 Codex。

### 推荐用法

安装后，可以直接对 Codex 说：

```text
使用 $remote-server-workflow 配置新的 Linux 服务器 SSH 连接。
服务器地址：example.com
SSH 用户名：developer
SSH 端口：22
希望使用的别名：dev-server
```

Skill 会先检查计划和别名冲突。实际安装公钥时会弹出 CMD，请核对服务器指纹，然后在 CMD 中输入服务器密码。密钥默认不设置口令，以支持 Codex 后续非交互连接；如果需要带口令的私钥，应改用 `ssh-agent` 工作流。

连接成功后，可以继续提供项目与 Git 信息：

```text
远程项目路径：/home/developer/my-project
Git 用户名：Example User
Git 邮箱：user@example.com
请初始化 main 分支，但暂时不要提交。
```

Git 身份默认写入当前项目的 `.git/config`，不会覆盖该服务器账户的全局 Git 身份。同一服务器上的不同项目可以使用不同用户名和邮箱。

### 直接运行辅助脚本

一般应让 Codex 根据 Skill 的安全流程调用脚本。需要人工检查时，可以先运行无修改的规划模式：

```powershell
.\scripts\configure-ssh-key.ps1 `
  -Alias "dev-server" `
  -UserName "developer" `
  -HostName "example.com" `
  -Port 22 `
  -PlanOnly

.\scripts\initialize-remote-git.ps1 `
  -Alias "dev-server" `
  -ProjectPath "/home/developer/my-project" `
  -UserName "Example User" `
  -UserEmail "user@example.com" `
  -PlanOnly
```

### 安全说明

- 不要把密码、私钥、Token 或 API 密钥写入聊天或项目注册表。
- 首次连接时，应通过可信来源核对服务器主机密钥指纹。
- Skill 不会自动创建无限制的 `NOPASSWD` sudo 规则。
- Git 初始化不会自动暂存、提交或推送文件。
- 项目路径不能是服务器根目录 `/`。
- 分发或提交本 Skill 前，应确认 `references/projects.md` 不含个人服务器信息。

### 目录结构

```text
remote-server-workflow/
├── SKILL.md
├── README.md
├── agents/
│   └── openai.yaml
├── references/
│   ├── bootstrap.md
│   ├── operations.md
│   ├── projects.md
│   └── sudo.md
└── scripts/
    ├── configure-ssh-key.ps1
    ├── initialize-remote-git.ps1
    └── ssh-preflight.ps1
```

`references/projects.md` 是每位用户自己的可变配置。安装后由 Codex 根据已验证的 SSH 别名和项目路径填写。

### 许可证

本项目采用 [MIT License](LICENSE)。

---

## English

### Overview

This reusable Codex Skill safely configures SSH key access from Windows to Linux servers, manages mutable remote project mappings, initializes repository-local Git identity, and applies reviewable Git checkpoint and privilege rules during remote development.

Key capabilities:

- Generate a dedicated Ed25519 key from a server address, SSH username, port, and alias.
- Open a visible CMD window for direct password entry; the password never enters chat, scripts, or logs.
- Install the public key, verify key authentication, then back up and update Windows OpenSSH configuration.
- Maintain multiple hosts and projects through a mutable project registry.
- Run read-only checks for connection identity, project path, Git status, Codex CLI, and sudo capability.
- Initialize a `main` repository and set repository-local `user.name` and `user.email`.
- Audit `.gitignore`, file count and size, datasets, model weights, and sensitive files before a baseline commit.
- Keep Codex action approval separate from Linux `sudo` authentication.

### Requirements

This release currently targets:

- Windows 10 or Windows 11
- PowerShell 7 or Windows PowerShell 5.1
- Windows OpenSSH Client with `ssh.exe` and `ssh-keygen.exe`
- An SSH-accessible Linux server
- Password or keyboard-interactive authentication enabled for the first public-key installation
- Git installed remotely for repository initialization
- Common remote Linux tools: `bash`, `base64`, and `realpath`

### Installation

Copy the complete `remote-server-workflow` folder into the current Windows user's personal Skills directory:

```powershell
New-Item -ItemType Directory -Path "$env:USERPROFILE\.agents\skills" -Force
Copy-Item -LiteralPath "D:\Downloads\remote-server-workflow" `
  -Destination "$env:USERPROFILE\.agents\skills\remote-server-workflow" `
  -Recurse
```

The final path must be:

```text
C:\Users\<your-user-name>\.agents\skills\remote-server-workflow\SKILL.md
```

Codex normally detects the new Skill automatically. Restart Codex if it does not appear.

### Recommended usage

Ask Codex:

```text
Use $remote-server-workflow to configure a new Linux server SSH connection.
Server: example.com
SSH user: developer
SSH port: 22
Desired alias: dev-server
```

The Skill reviews the plan and checks alias conflicts first. During public-key installation, verify the server fingerprint and enter the server password only in the visible CMD window. Generated keys have no passphrase by default to support unattended Codex connections; use an `ssh-agent` workflow if passphrase protection is required.

After the connection succeeds, provide the project and Git identity:

```text
Remote project path: /home/developer/my-project
Git user name: Example User
Git email: user@example.com
Initialize main, but do not commit yet.
```

Git identity is written to the project's `.git/config` by default and does not overwrite the remote account's global identity. Different repositories on the same server may use different names and emails.

### Direct script planning

Codex should normally invoke the scripts according to the Skill's safety workflow. For manual inspection, use the non-mutating planning mode first:

```powershell
.\scripts\configure-ssh-key.ps1 `
  -Alias "dev-server" `
  -UserName "developer" `
  -HostName "example.com" `
  -Port 22 `
  -PlanOnly

.\scripts\initialize-remote-git.ps1 `
  -Alias "dev-server" `
  -ProjectPath "/home/developer/my-project" `
  -UserName "Example User" `
  -UserEmail "user@example.com" `
  -PlanOnly
```

### Security notes

- Never place passwords, private keys, tokens, or API keys in chat or the project registry.
- Verify the server host-key fingerprint through a trusted source on first connection.
- The Skill never creates blanket `NOPASSWD` sudo rules automatically.
- Git initialization does not automatically stage, commit, or push files.
- A registered project path must never be the server root `/`.
- Before redistributing the Skill, ensure `references/projects.md` contains no personal server entries.

### Layout

```text
remote-server-workflow/
├── SKILL.md
├── README.md
├── agents/
│   └── openai.yaml
├── references/
│   ├── bootstrap.md
│   ├── operations.md
│   ├── projects.md
│   └── sudo.md
└── scripts/
    ├── configure-ssh-key.ps1
    ├── initialize-remote-git.ps1
    └── ssh-preflight.ps1
```

`references/projects.md` is mutable per-user configuration. Codex fills it only after validating an SSH alias and remote project path.

### License

This project is licensed under the [MIT License](LICENSE).
