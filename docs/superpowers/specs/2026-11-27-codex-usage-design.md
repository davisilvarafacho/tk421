# Codex usage

Mirror the existing Claude plan-limit UI. Put Codex immediately after Claude in the toolbar, and a Codex plan widget immediately below Audio on the right desktop column. Remove the btop terminal widget from startup and its window rule; leave lavat intact.

Reuse UsageChip, UsageCard and UsageWidget with provider properties; retain Claude defaults. Codex uses the existing Material Symbols Sharp `code` through Icon.qml, Theme.iconSize and Theme.imperial. Keep English UI text, Geist and Orbitron, existing spacing, meters and animations. Prototype: prototypes/codex-usage/index.html.

Read ~/.codex/auth.json (or CODEX_HOME/auth.json) and the same ChatGPT usage endpoint the Codex client uses. Never log, persist or refresh tokens; never follow authenticated redirects. Standard-library Python prints one JSON result, sanitizing all failures. Display used percentages and reset times for 5-hour and weekly windows; absent windows stay absent. Poll every five minutes, retry offline after one minute, and provide independent codexUsage IPC toggle/refresh/status.

Alternatives: duplicated visual components risk drift; a generic provider framework adds unnecessary scope. Parameterizing only the three existing visual components keeps both providers consistent, with an independent service and fetcher for Codex.

Validation: offline unit tests for response normalization, credentials, HTTP/network failures and token handling; existing usage and QML tests; running shell IPC and cropped screenshots. No commits requested.
