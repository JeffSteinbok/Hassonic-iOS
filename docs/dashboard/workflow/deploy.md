# Deploy a dashboard to Home Assistant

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

After uploading, the script re-fetches the file under `/local/` (`CONFIG_NAME` from `Config/Local.xcconfig`) and compares
bytes, so a stale or mis-pathed write fails loudly instead of silently.

<!-- nav -->
---

← [Validate a dashboard](validate.md) · [Back to index](../README.md) · [Try a dashboard in the simulator](simulator.md) →
