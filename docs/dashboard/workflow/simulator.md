# Try a dashboard in the simulator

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

## Live reload

`--watch` re-injects whenever the file changes. Debug builds watch the Documents
directory and reparse in place, so only the first injection relaunches the app — every
save after that redraws the running app, keeping whichever tab you are on.

A save that fails validation is reported and *not* injected, so the last good dashboard
stays on screen and the next save can fix it. An override that parses at inject time but
not in the app leaves the dashboard alone too, and names the problem in the warning
banner. `--clear` while watching is refused; run it afterwards, and the running app falls
back to the cached-or-bundled dashboard the way a fresh launch would.

<!-- nav -->
---

← [Deploy a dashboard to Home Assistant](deploy.md) · [Back to index](../README.md) · [Tooling](../tooling.md) →
