# Validate a dashboard

Three scripts cover the loop. They all validate against the app's real schema first —
`scripts/config-validator` is a SwiftPM executable whose sources symlink
`Hassonic/DashboardConfiguration.swift`, so it cannot drift from what the app
enforces, and it prints the same message the app would show.

```sh
scripts/validate_config.sh path/to/dashboard.yaml   # defaults to the bundled config
scripts/validate_config.sh -                        # read from stdin
```

Exit status is 0 for a valid file and 1 otherwise. A valid file prints its pages,
sections, and card types, and warns about card types the app does not recognize
(almost always a typo — they render as placeholders). An invalid file prints the
failing key, for example:

```
INVALID dashboard.yaml
  missing "system_icon" at pages[1]
```

The first run builds the package (a few seconds); later runs are instant.

<!-- nav -->
---

← [Assistant](../features/assistant.md) · [Back to index](../README.md) · [Deploy a dashboard to Home Assistant](deploy.md) →
