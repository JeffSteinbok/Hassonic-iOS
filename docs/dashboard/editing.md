# Editing, checking and deploying

## The loop

Three scripts cover the loop. They all validate against the app's real schema first —
`scripts/config-validator` is a SwiftPM executable whose sources symlink
`Hassonic/DashboardConfiguration.swift`, so it cannot drift from what the app
enforces, and it prints the same message the app would show.

### 1. Validate locally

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

### 2. Deploy to Home Assistant

Home Assistant has no REST API that writes into `config/www`, so the upload needs
either SSH or a mounted config share. Credentials come from the gitignored `.ha.env`
at the repository root:

| Variable | Used for |
|---|---|
| `HA_URL` | Base URL, used to verify the upload |
| `HA_TOKEN` | Long-lived token (optional for `/local`) |
| `HA_SSH_TARGET` | `user@host` for `--via ssh` |
| `HA_SSH_PORT` | SSH port, if not 22 |
| `HA_WWW_DIR` | `www` directory; `/config/www` on the HA host, or a local mount for `--via copy` |

```sh
scripts/deploy_config.py dashboard.yaml              # validate, scp, verify
scripts/deploy_config.py dashboard.yaml --via copy   # write to a mounted HA_WWW_DIR
scripts/deploy_config.py --check                     # validate what is deployed now
```

After uploading, the script re-fetches `/local/hassonic.yaml` and compares
bytes, so a stale or mis-pathed write fails loudly instead of silently.

### 3. Inject into a booted simulator

Fastest way to see a layout change without touching Home Assistant:

```sh
scripts/inject_config.py dashboard.yaml            # validate, inject, relaunch the app
scripts/inject_config.py dashboard.yaml --watch    # ...then reload on every save
scripts/inject_config.py --clear                   # drop back to Home Assistant
```

This writes `Documents/config-override.yaml` into the simulator's app container.
**Debug builds read that file instead of fetching from Home Assistant** and keep using
it across reconnects.
Release builds ignore it entirely. Writing the `hassonic.dashboard.lastKnownGoodYAML`
default directly also works, but the next successful fetch overwrites it, so the override
file is the one that sticks.

#### Live reload

`--watch` re-injects whenever the file changes. Debug builds watch the Documents
directory and reparse in place, so only the first injection relaunches the app — every
save after that redraws the running app, keeping whichever tab you are on.

A save that fails validation is reported and *not* injected, so the last good dashboard
stays on screen and the next save can fix it. An override that parses at inject time but
not in the app leaves the dashboard alone too, and names the problem in the warning
banner. `--clear` while watching is refused; run it afterwards, and the running app falls
back to the cached-or-bundled dashboard the way a fresh launch would.

## Tooling

| command | what it does |
|---|---|
| `scripts/validate_config.sh <file>` | checks a file against the real schema, no device needed |
| `scripts/inject_config.py <file>` | pushes it into a booted simulator and relaunches |
| `scripts/deploy_config.py <file>` | uploads to Home Assistant and verifies by re-fetching |

The validator's sources symlink the app's own config types, so it cannot
drift from what the app accepts.

## Troubleshooting

Parse failures name the offending key and its path, with array indices as `[n]` and
`the top level` for the document root:

| Message | Cause |
|---|---|
| `missing "entity" at pages[0].sections[0].cards[1]` | A required key is absent |
| `version: expected Int, found a value of a different type` | `version: "1"` instead of `version: 1` |
| `pages[0].title: expected a single value, found a value of a different type` | A list or block where a scalar belongs |
| `the top level: The given data was not valid YAML. (8:1: error: scanner: ...)` | YAML syntax, usually a tab used for indentation |
| `Home Assistant returned a web page instead of the dashboard YAML.` | The `/local` route was not registered — Home Assistant was still starting, or the file is not in `www` |

The warning on the dashboard is sticky: it clears only on the next successful fetch,
which happens on the next launch, return to the foreground, or pull-to-refresh.

[Back to the dashboard reference](README.md)
