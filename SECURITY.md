# Security Policy

`contextd` exposes read-only system, game, and hardware context over public Varlink sockets and an optional RGB lighting control socket restricted to root and the `contextd-rgb` group.

## Supported Versions

The latest release on `master`. Fixes ship in a new release and are not backported.

## Reporting a Vulnerability

Please **do not** open a public issue with exploit details. Report vulnerabilities privately via GitHub Security Advisories:

- [Report a vulnerability](https://github.com/shanefagan/contextd/security/advisories/new) (**Security** tab → **Report a vulnerability**)

Useful details to include:
- Affected component (`contextd`, `contextd-client`, `contextd-focus`, or `openrgb-contextd-bridge`) and version
- Distribution, kernel, and systemd version
- Steps to reproduce or proof of concept
- Suggested mitigation, if any

Expect an initial response within a week.

## Security Model & Scope

In scope:
- Bypassing socket permissions on `/run/contextd/private/contextd-rgb-control.socket` (`0660`, group `contextd-rgb`) or `auth.authorized_units` system-unit checks
- Spoofing or unregistering another user's PID via `RegisterController()` or `ReportFocus()` (validated against `SO_PEERCRED`)
- Denial of service, memory exhaustion, or panic triggered by malformed Varlink or OpenRGB SDK messages
- Privilege escalation or unsafe path handling in packaging scripts or systemd units

Out of scope (by design):
- Local users reading public sockets (`contextd.socket`, `contextd-rgb-observer.socket`, mode `0666`)
- Actions performed by root or members of the `contextd-rgb` group when allowed by `/etc/contextd/config.toml`
