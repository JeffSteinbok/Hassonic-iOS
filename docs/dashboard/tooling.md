# Tooling

| command | what it does |
|---|---|
| `scripts/validate_config.sh <file>` | checks a file against the real schema, no device needed |
| `scripts/inject_config.py <file>` | pushes it into a booted simulator and relaunches |
| `scripts/deploy_config.py <file>` | uploads to Home Assistant and verifies by re-fetching |

The validator's sources symlink the app's own config types, so it cannot
drift from what the app accepts.

See [validate](workflow/validate.md), [deploy](workflow/deploy.md) and the
[simulator](workflow/simulator.md) for each.

<!-- nav -->
---

← [Try a dashboard in the simulator](workflow/simulator.md) · [Back to index](README.md) · [Troubleshooting](troubleshooting.md) →
