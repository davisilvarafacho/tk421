# Codex Usage Implementation Plan

> Execute inline, preserving the user's existing dirty workspace. No commits requested.

**Goal:** Add Codex next to Claude, add its desktop widget below Audio, remove btop.
**Architecture:** Independent stdlib fetcher and QML singleton, shared existing visuals with Claude defaults.
**Tech Stack:** Python stdlib, QtQuick, Quickshell.
**Spec:** docs/superpowers/specs/2026-11-27-codex-usage-design.md

- [ ] Test fetcher first: map usage/reset timestamps; reject malformed data; preserve absent windows; sanitize credentials, API-key-only login, HTTP errors and network failure; do not follow redirects.
- [ ] Implement usage/codex_fetch.py and services/CodexUsage.qml; register singleton.
- [ ] Parameterize UsageChip/UsageCard/UsageWidget with unchanged Claude defaults; add Codex instances in Toolbar, shell and below Audio. Use Icon.qml with code and Theme sizes.
- [ ] Remove btop startup entry and rule, close only its dedicated window if present.
- [ ] Run usage and QML suites, live fetch, reload and inspect IPC/logs/screenshots. Review the diff.

Review focus: absent windows must not show zero use; expired login must not rotate tokens; malformed/network failures must not expose secrets; independent cards must not overlap; lavat and existing uncommitted edits must survive.
