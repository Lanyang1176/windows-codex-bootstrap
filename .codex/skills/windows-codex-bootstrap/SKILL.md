---
name: windows-codex-bootstrap
description: Use when working inside this repository to explain, run, or debug the Windows Codex post-install bootstrap flow after Codex is already installed, logged in, and API-ready.
---

# Windows Codex Bootstrap

## Overview

This repository is a Windows post-install bootstrap for Codex.

Assumption:

1. Codex is already installed
2. Codex is already logged in
3. API is already working

This repo starts after that point.

## When to Use

Use this skill when:

- the user asks Codex to set up the remaining Windows environment from this repo
- the user wants to understand what this bootstrap will do
- the user wants to run or debug one of the modules under `windows/modules/`
- the user wants to know which steps are automatic vs manual

Do not use this skill when:

- Codex itself is not yet installed
- Codex login or API is not ready
- the task is about generic Windows setup outside this repo

## Repo Contract

The source of truth is:

- `windows/manifest.json` for desired workflow and module order
- `windows/bootstrap.ps1` for orchestration
- `windows/lib/common.ps1` for shared helpers and state handling
- `docs/` for operator guidance

Do not invent a different flow when the manifest already defines one.

## Default Execution Order

1. `00-preflight`
2. `01-state-backup`
3. `02-prompts-agents`
4. `03-skills`
5. `04-superpowers`
6. `05-omx`
7. `07-doctor`
8. `08-smoke-test`

`06-feishu` is present but disabled by default.

Reason: current project preference is to let Feishu CLI be configured manually first, instead of making it part of the default automatic path.

## Manual vs Automatic Boundaries

### Automatic by default

- workdir preparation
- state/log/backup initialization
- prompts and AGENTS installation
- curated skills installation
- Superpowers installation wiring
- OMX installation and setup
- doctor report generation
- smoke test generation

### Manual by default

- Feishu CLI auth / SSO
- any environment-specific app secret handling
- any security or elevation prompt that requires human confirmation

## Working Rules

When operating in this repo:

1. Read `windows/manifest.json` before changing module order or module enablement.
2. Keep changes small and local to the right file.
3. Do not bypass `01-state-backup` when designing write flows.
4. Prefer user-scope installation unless the user explicitly wants machine-scope changes.
5. Treat Feishu as optional and manual unless the user explicitly asks to enable `06-feishu`.
6. Report status in terms of Core Success first, then Full Success only if Feishu is enabled and verified.

## Quick Repo Map

### Docs

- `docs/seed-prompt.md` — first prompt pasted into Codex on the target machine
- `docs/operator-runbook.md` — operator procedure
- `docs/acceptance-checklist.md` — acceptance checklist

### Config

- `prompts/base.md`
- `prompts/office.md`
- `templates/AGENTS.md`
- `skills/curated-list.json`

### Windows Flow

- `windows/bootstrap.ps1`
- `windows/manifest.json`
- `windows/lib/common.ps1`
- `windows/modules/*.ps1`

## Recommended Response Pattern

When the user asks Codex to work on this repo, respond in this order:

1. State which module or file is the source of truth for the requested change
2. State whether the step is automatic or manual
3. Make the smallest correct change
4. Validate what can actually be validated
5. Report remaining manual steps explicitly

## Common Cases

### User says: “run the bootstrap”

- Verify Codex/API preconditions are already satisfied
- Use `windows/manifest.json` + `windows/bootstrap.ps1`
- Do not silently enable Feishu unless asked

### User says: “why did bootstrap stop?”

- Check `runtime/state/state.json`
- Check the last module result
- Check dependency blocking before blaming the current module

### User says: “enable Feishu too”

- Explain that `06-feishu` is disabled by default
- Enable it intentionally
- Call out that browser/SSO interaction is still manual

## Success Language

Use these terms consistently:

- Core Success: default automatic path passed
- Full Success: Core Success plus Feishu path also passed

Do not claim Full Success if Feishu remains manual or disabled.
