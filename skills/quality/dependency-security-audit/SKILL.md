---
name: dependency-security-audit
description: Audit project dependencies and code for security vulnerabilities, outdated/risky packages, and supply-chain issues. Use before a release, when adding a dependency, on a "is this safe?" question, or during a security pass.
allowed-tools: Bash(npm audit:*), Bash(pnpm audit:*), Bash(pip-audit:*), Bash(uv pip list:*), Read, Grep, Glob
---

# Dependency & Security Audit

A standing audit of the dependency tree and codebase (complements `/security-review`, which
only looks at a pending diff). Read-only - propose fixes, never auto-upgrade.

## 1. Enumerate and scan dependencies
Run the ecosystem auditor(s) that apply, and note results:

- npm: !`npm audit --json 2>/dev/null || true`
- pnpm: !`pnpm audit --json 2>/dev/null || true`
- pip: !`pip-audit --format json 2>/dev/null || true`
- uv: !`uv pip list --outdated 2>/dev/null || true`

## 2. Flag risky dependencies
- Known **CVEs** with severity and the fixed version.
- Packages **>1 major version behind** or unmaintained (no release in ~2 years).
- **Newly added / low-download** packages (typosquat and supply-chain risk) - check the
  real package name and publisher.

## 3. Scan the code for classic issues
Grep for: hardcoded secrets/tokens, `eval`/dynamic code exec, unsafe deserialization
(`pickle`, `yaml.load`, `vm`), SQL built by string concatenation, missing input validation
at boundaries, and overly broad file/network permissions.

## 4. Report by severity
Tag each finding **P0 to P3** (P0 = exploitable now, P3 = hygiene) with: what, where
(`file:line`), impact, and the exact remediation (`upgrade X to Y`, the command to run).
Order P0 first. Recommend but do not apply upgrades - breaking changes need a human.

## Notes
- Prefer running this in a forked/isolated context if available so scan noise stays out of
  the main conversation; return only the summary.
- Never print full secret values you find - report the location and that it's exposed.
