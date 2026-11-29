#!/usr/bin/env python3

"""Sets the public Hassonic app up with Apple, through the App Store Connect
API, so scripts/testflight.sh --public can sign and upload it:

1. Registers its bundle IDs: the app (net.steinbok.Hassonic) and its widget
   extension (….Widgets). The public app needs no capabilities enabled on
   them: no push, App Groups or iCloud; Live Activities and App Intents need
   none.
2. Makes an App Store provisioning profile for each, "AppStore <bundle ID>",
   with the team's Apple Distribution certificate, and installs them where
   Xcode looks. The API key can't use Xcode's cloud signing, so the public
   app is exported with these, signed manually.

Run it once before the first upload, and again after the distribution
certificate is renewed; running it again only reports and reinstalls.

    ASC_KEY_PATH=~/.appstoreconnect/private_keys/AuthKey_XXXX.p8 \
    ASC_KEY_ID=XXXX ASC_ISSUER_ID=… scripts/asc_public_app.py [--check]

--check only lists what's there. The IDs come from Config/Public.xcconfig.
The app's record in App Store Connect can't be made through the API; see
docs/app-store/release-checklist.md.

Python's standard library and the system openssl only: the API's ES256 token
is signed with `openssl dgst`.
"""

import argparse
import base64
import datetime
import json
import os
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from build_settings import xcconfig_value  # noqa: E402

API = "https://api.appstoreconnect.apple.com/v1"


def b64url(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode()


def der_to_raw(signature: bytes) -> bytes:
    """openssl writes ECDSA signatures as DER; JWT wants r and s, 32 bytes each."""
    def integer(at):
        assert signature[at] == 0x02
        length = signature[at + 1]
        value = signature[at + 2:at + 2 + length]
        return value.lstrip(b"\x00").rjust(32, b"\x00"), at + 2 + length
    assert signature[0] == 0x30
    start = 3 if signature[1] & 0x80 else 2
    r, after = integer(start)
    s, _ = integer(after)
    return r + s


def token(key_path: str, key_id: str, issuer: str) -> str:
    now = int(time.time())
    header = b64url(json.dumps({"alg": "ES256", "kid": key_id, "typ": "JWT"}).encode())
    claims = b64url(json.dumps({"iss": issuer, "iat": now, "exp": now + 15 * 60,
                                "aud": "appstoreconnect-v1"}).encode())
    signing_input = f"{header}.{claims}".encode()
    der = subprocess.run(["openssl", "dgst", "-sha256", "-sign", os.path.expanduser(key_path)],
                         input=signing_input, capture_output=True, check=True).stdout
    return f"{header}.{claims}.{b64url(der_to_raw(der))}"


def request(method: str, path: str, jwt: str, body=None):
    req = urllib.request.Request(API + path, method=method,
                                 data=json.dumps(body).encode() if body else None,
                                 headers={"Authorization": f"Bearer {jwt}", "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req) as response:
            return json.load(response)
    except urllib.error.HTTPError as error:
        sys.exit(f"{method} {path}: HTTP {error.code}\n{error.read().decode()}")


def public_ids() -> list:
    """(identifier, name) for the public app and its widgets, from Public.xcconfig."""
    app = xcconfig_value("APP_BUNDLE_ID", "Public.xcconfig")
    name = xcconfig_value("APP_NAME", "Public.xcconfig")
    return [(app, name), (f"{app}.Widgets", f"{name} Widgets")]


PROFILES = Path.home() / "Library/Developer/Xcode/UserData/Provisioning Profiles"


def profile_name(identifier: str) -> str:
    """What testflight.sh --public asks for."""
    return f"AppStore {identifier}"


def distribution_certificate(jwt: str) -> str:
    """The team's newest valid Apple Distribution certificate whose private key
    is in this Mac's keychain."""
    keychain = subprocess.run(["security", "find-identity", "-v", "-p", "codesigning"],
                              capture_output=True, text=True).stdout
    now = datetime.datetime.now(datetime.timezone.utc)
    certificates = [c for c in request("GET", "/certificates?filter[certificateType]=DISTRIBUTION&limit=50", jwt)["data"]
                    if datetime.datetime.fromisoformat(c["attributes"]["expirationDate"]) > now]
    usable = [c for c in certificates if c["attributes"]["name"] in keychain]
    if not usable:
        sys.exit("No Apple Distribution certificate with its private key in this keychain. "
                 "Make one in Xcode → Settings → Accounts → Manage Certificates.")
    return max(usable, key=lambda c: c["attributes"]["expirationDate"])["id"]


def install(profile: dict) -> None:
    attributes = profile["attributes"]
    PROFILES.mkdir(parents=True, exist_ok=True)
    (PROFILES / f"{attributes['uuid']}.mobileprovision").write_bytes(base64.b64decode(attributes["profileContent"]))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--check", action="store_true", help="Only list what's registered")
    args = parser.parse_args()
    try:
        key_path, key_id, issuer = (os.environ[k] for k in ("ASC_KEY_PATH", "ASC_KEY_ID", "ASC_ISSUER_ID"))
    except KeyError:
        sys.exit("Set ASC_KEY_PATH, ASC_KEY_ID and ASC_ISSUER_ID.")
    jwt = token(key_path, key_id, issuer)

    certificate = None
    for identifier, name in public_ids():
        query = urllib.parse.urlencode({"filter[identifier]": identifier, "filter[platform]": "IOS"})
        found = [item for item in request("GET", f"/bundleIds?{query}", jwt)["data"]
                 if item["attributes"]["identifier"] == identifier]
        if found:
            bundle = found[0]
            print(f"{identifier}: registered as \"{bundle['attributes']['name']}\" ({bundle['id']})")
        elif args.check:
            print(f"{identifier}: not registered")
            continue
        else:
            bundle = request("POST", "/bundleIds", jwt, {"data": {"type": "bundleIds", "attributes": {
                "identifier": identifier, "name": name, "platform": "IOS"}}})["data"]
            print(f"{identifier}: registered as \"{name}\" ({bundle['id']})")

        wanted = profile_name(identifier)
        profiles = [p for p in request("GET", f"/bundleIds/{bundle['id']}/profiles?limit=50", jwt)["data"]
                    if p["attributes"]["name"] == wanted and p["attributes"]["profileState"] == "ACTIVE"]
        if profiles:
            profile = profiles[0]
            print(f"  profile \"{wanted}\": active, expires {profile['attributes']['expirationDate'][:10]}")
        elif args.check:
            print(f"  profile \"{wanted}\": missing")
            continue
        else:
            certificate = certificate or distribution_certificate(jwt)
            profile = request("POST", "/profiles", jwt, {"data": {
                "type": "profiles", "attributes": {"name": wanted, "profileType": "IOS_APP_STORE"},
                "relationships": {"bundleId": {"data": {"type": "bundleIds", "id": bundle["id"]}},
                                  "certificates": {"data": [{"type": "certificates", "id": certificate}]}}}})["data"]
            print(f"  profile \"{wanted}\": created")
        if not args.check:
            # The listing may leave out the content; fetch it to install.
            install(request("GET", f"/profiles/{profile['id']}", jwt)["data"])
            print("  installed for Xcode")

if __name__ == "__main__":
    main()
