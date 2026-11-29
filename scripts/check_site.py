#!/usr/bin/env python3

"""Checks the website, and the dashboard reference it links to, before GitHub
Pages serves it.

The site's front page is also Hassonic's sign-in client ID: Home Assistant
fetches it during every login and looks for

    <link rel="redirect_uri" href="hassonic://auth-callback">

in its <head>, reading only the first 10 KB. Without the tag nobody using the
default sign-in page can log in, so this fails if it's missing, outside
<head>, or too far down.

    scripts/check_site.py docs/index.html           # the source page
    scripts/check_site.py _site --built             # what Jekyll built
    scripts/check_site.py --docs                    # docs/dashboard only

With --built it also checks every link on every built page: a link within
the site must reach a built file (and its #anchor, if any), and a link to
this repo on GitHub (blob/main/...) must name a file that's here, with an
anchor that matches one of its headings. The dashboard reference
(docs/dashboard, read on GitHub and not published) gets the same check for
its relative links, and must have a page for every card type the app
decodes. Links to other sites aren't fetched.
"""

import re
import sys
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote, urlsplit

REDIRECT = "hassonic://auth-callback"
READ_LIMIT = 10 * 1024
# Pages the landing page and the layout link to.
PAGES = ["setup.html", "configuration.html", "faq.html", "sign-in-page.html",
         "privacy.html", "support.html"]

REPO = Path(__file__).resolve().parent.parent
GITHUB = "https://github.com/JeffSteinbok/Hassonic-iOS/blob/main/"
DASHBOARD = REPO / "docs" / "dashboard"
DECODER = REPO / "Hassonic" / "DashboardConfiguration.swift"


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


class Links(HTMLParser):
    """Every href and src on a page, and every id it defines."""

    def __init__(self):
        super().__init__()
        self.links = []
        self.ids = set()
        self.details = False

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if tag == "details":
            self.details = True
        if attrs.get("id"):
            self.ids.add(attrs["id"])
        for key in ("href", "src"):
            if attrs.get(key):
                self.links.append(attrs[key])


def parse(path: Path) -> Links:
    links = Links()
    links.feed(path.read_text(encoding="utf-8"))
    return links


def github_slug(heading: str) -> str:
    """The anchor GitHub gives a Markdown heading."""
    text = re.sub(r"<[^>]+>", "", heading).strip().lower()
    text = re.sub(r"[^\w\- ]", "", text)
    return text.replace(" ", "-")


def markdown_anchors(path: Path) -> set:
    anchors, seen, fenced = set(), {}, False
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("```"):
            fenced = not fenced
        elif not fenced and (m := re.match(r"#{1,6}\s+(.*?)\s*(\{#([\w-]+)\})?$", line)):
            if m.group(3):
                anchors.add(m.group(3))
            slug = github_slug(m.group(1))
            n = seen.get(slug, 0)
            seen[slug] = n + 1
            anchors.add(slug if n == 0 else f"{slug}-{n}")
    return anchors


def check_repo_file(path: Path, fragment: str, where: str) -> list:
    if not path.exists():
        return [f"{where}: {path.relative_to(REPO)} doesn't exist"]
    if fragment and path.suffix == ".md" and fragment not in markdown_anchors(path):
        return [f"{where}: {path.relative_to(REPO)} has no heading #{fragment}"]
    return []


def check_github_link(url: str, where: str) -> list:
    if not url.startswith(GITHUB):
        return []
    parts = urlsplit(url)
    path = REPO / unquote(parts.path[len(urlsplit(GITHUB).path):])
    return check_repo_file(path, parts.fragment, where)


def check_built_links(site: Path) -> list:
    problems = []
    pages = {page: parse(page) for page in site.rglob("*.html")}
    for page, links in pages.items():
        where = page.relative_to(site)
        if links.details:
            problems.append(f"{where}: has a <details> section; questions go on the FAQ page")
        for link in links.links:
            parts = urlsplit(link)
            if parts.scheme in ("http", "https"):
                problems += check_github_link(link, str(where))
                continue
            if parts.scheme or link.startswith("//"):
                continue  # mailto:, data:, another site
            if parts.path.startswith("/"):
                # Absolute paths carry the Pages base path, /Hassonic-iOS/.
                target = site / parts.path.split("/", 2)[-1]
            else:
                target = (page.parent / unquote(parts.path)) if parts.path else page
            if target.is_dir():
                target = target / "index.html"
            if not target.exists():
                problems.append(f"{where}: {link} doesn't reach a built file")
            elif parts.fragment and target.suffix == ".html":
                ids = pages.get(target, None) or parse(target)
                if parts.fragment not in ids.ids:
                    problems.append(f"{where}: {link} has no #{parts.fragment} on {target.relative_to(site)}")
    if (site / "dashboard").exists():
        problems.append(f"{site}/dashboard: the dashboard reference was published; it's read on GitHub")
    return problems


def check_dashboard_docs() -> list:
    problems = []
    for doc in sorted(DASHBOARD.rglob("*.md")):
        where = str(doc.relative_to(REPO))
        text = re.sub(r"```.*?```", "", doc.read_text(encoding="utf-8"), flags=re.S)
        for link in re.findall(r"\]\(([^)\s]+)\)", text) + re.findall(r'src="([^"]+)"', text):
            parts = urlsplit(link)
            if parts.scheme in ("http", "https"):
                problems += check_github_link(link, where)
            elif not parts.scheme:
                target = (doc.parent / unquote(parts.path)).resolve() if parts.path else doc
                problems += check_repo_file(target, parts.fragment, where)
    # One page per card type the app decodes.
    decoder = DECODER.read_text(encoding="utf-8")
    switch = decoder[decoder.index("switch type {"):decoder.index("default:", decoder.index("switch type {"))]
    for card in re.findall(r'case "([a-z_]+)":', switch):
        page = DASHBOARD / "cards" / f"{card}.md"
        if not page.exists():
            problems.append(f"{page.relative_to(REPO)}: missing; the app decodes a '{card}' card")
        elif f"cards/{card}.md" not in (DASHBOARD / "README.md").read_text(encoding="utf-8"):
            problems.append(f"docs/dashboard/README.md: doesn't link cards/{card}.md")
    return problems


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
    if sys.argv[1:] == ["--docs"]:
        problems = check_dashboard_docs()
        if problems:
            print("\n".join(problems), file=sys.stderr)
            sys.exit(1)
        print("docs/dashboard: every link resolves, every card type has a page")
        return
    target = Path(sys.argv[1])
    built = "--built" in sys.argv
    problems = check_client_id_page(target / "index.html" if target.is_dir() else target)
    if built:
        problems += check_built_links(target)
        problems += check_dashboard_docs()
        for page in PAGES:
            path = target / page
            if not path.exists():
                problems.append(f"{path}: missing")
            elif "assets/site.css" not in path.read_text(encoding="utf-8"):
                problems.append(f"{path}: not built with the site's layout")
    if problems:
        print("\n".join(problems), file=sys.stderr)
        sys.exit(1)
    print(f"{target}: sign-in tag present" + (", every page built and every link resolves" if built else ""))


if __name__ == "__main__":
    main()
