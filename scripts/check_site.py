#!/usr/bin/env python3

"""Checks the website before GitHub Pages serves it.

The site's front page is also Hassonic's sign-in client ID: Home Assistant
fetches it during every login and looks for

    <link rel="redirect_uri" href="hassonic://auth-callback">

in its <head>, reading only the first 10 KB. Without the tag nobody using the
default sign-in page can log in, so this fails if it's missing, outside
<head>, or too far down.

    scripts/check_site.py docs/index.html           # the source page
    scripts/check_site.py _site --built             # what Jekyll built
"""

import sys
from html.parser import HTMLParser
from pathlib import Path

REDIRECT = "hassonic://auth-callback"
READ_LIMIT = 10 * 1024
# Pages the landing page and the layout link to.
PAGES = ["setup.html", "configuration.html", "sign-in-page.html", "build-your-own.html",
         "privacy.html", "support.html"]


class Head(HTMLParser):
    def __init__(self):
        super().__init__()
        self.in_head = False
        self.redirects = []

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if tag == "head":
            self.in_head = True
        elif tag == "link" and self.in_head and (attrs.get("rel") or "").lower() == "redirect_uri":
            self.redirects.append(attrs.get("href"))

    def handle_endtag(self, tag):
        if tag == "head":
            self.in_head = False


def check_client_id_page(path: Path) -> list:
    data = path.read_bytes()
    problems = []
    for text, where in [(data.decode("utf-8"), "the page"), (data[:READ_LIMIT].decode("utf-8", "ignore"), "its first 10 KB")]:
        head = Head()
        head.feed(text)
        if REDIRECT not in head.redirects:
            problems.append(f'{path}: no <link rel="redirect_uri" href="{REDIRECT}"> in the <head> of {where}')
    return problems


def main():
    target = Path(sys.argv[1])
    built = "--built" in sys.argv
    problems = check_client_id_page(target / "index.html" if target.is_dir() else target)
    if built:
        for page in PAGES:
            path = target / page
            if not path.exists():
                problems.append(f"{path}: missing")
            elif "assets/site.css" not in path.read_text(encoding="utf-8"):
                problems.append(f"{path}: not built with the site's layout")
    if problems:
        print("\n".join(problems), file=sys.stderr)
        sys.exit(1)
    print(f"{target}: sign-in tag present" + (", every page built" if built else ""))


if __name__ == "__main__":
    main()
