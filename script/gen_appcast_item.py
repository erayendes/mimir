#!/usr/bin/env python3
"""Prepend a new <item> to appcast.xml for a given Mimir release."""

import argparse
import datetime
import os
import re
import sys

MIN_SYSTEM_VERSION = "14.0"

# Sparkle shows the notes in a web view about 640 by 235 points: short lines, no wasted margin.
STYLE = """<style>
:root { color-scheme: light dark; }
body { font: 13px/1.45 -apple-system, sans-serif; margin: 10px 14px; }
h4 { font-size: 11px; font-weight: 600; text-transform: uppercase; letter-spacing: .04em; opacity: .6; margin: 14px 0 6px; }
h4:first-child { margin-top: 0; }
ul { list-style: none; margin: 0; padding: 0; }
li { border-left: 2px solid rgba(128, 128, 128, .35); padding-left: 10px; margin: 0 0 9px; }
p { margin: 0 0 9px; }
</style>"""


def split_languages(notes):
    """English above a line of '---', Turkish below it. Without that line: one language."""
    parts = re.split(r"^\s*(?:---|—)\s*$", notes, maxsplit=1, flags=re.M)
    return [("en", parts[0]), ("tr", parts[1])] if len(parts) == 2 else [(None, notes)]


def md_to_html(text):
    """Convert the subset of markdown used in Mimir release notes to HTML."""
    def inline(s):
        # **bold** → <b>bold</b> and [text](url) → <a>, inside paragraphs, list items, blockquotes.
        s = re.sub(r"\[([^\]]+)\]\((https?://[^)\s]+)\)", r'<a href="\2">\1</a>', s)
        return re.sub(r"\*\*(.+?)\*\*", r"<b>\1</b>", s)
    lines = text.strip().splitlines()
    out = []
    in_ul = False
    for line in lines:
        # h4 → section heading
        if line.startswith("#### "):
            if in_ul:
                out.append("</ul>")
                in_ul = False
            out.append(f"<h4>{line[5:].strip()}</h4>")
        # list item
        elif line.startswith("- "):
            if not in_ul:
                out.append("<ul>")
                in_ul = True
            out.append(f"<li>{inline(line[2:].strip())}</li>")
        # horizontal rule (EN/TR separator)
        elif line.strip() in ("---", "—"):
            if in_ul:
                out.append("</ul>")
                in_ul = False
            out.append("<hr>")
        # blockquote
        elif line.startswith("> "):
            if in_ul:
                out.append("</ul>")
                in_ul = False
            out.append(f"<blockquote>{inline(line[2:].strip())}</blockquote>")
        # bold text paragraph
        elif line.startswith("**") and line.endswith("**"):
            if in_ul:
                out.append("</ul>")
                in_ul = False
            out.append(f"<p><b>{line[2:-2]}</b></p>")
        # blank line → close list if open
        elif line.strip() == "":
            if in_ul:
                out.append("</ul>")
                in_ul = False
        else:
            if in_ul:
                out.append("</ul>")
                in_ul = False
            out.append(f"<p>{inline(line.strip())}</p>")
    if in_ul:
        out.append("</ul>")
    return "\n".join(out)


def build_item(version, build_number, url, signature, length, notes, pub_date, channel=None):
    # An item with no channel is the default one — everybody sees it. An item in a channel is
    # shown only to installs that asked for that channel, which is how a beta can sit in the same
    # feed as a stable release without being offered to people who didn't opt in.
    channel_line = f"      <sparkle:channel>{channel}</sparkle:channel>\n" if channel else ""
    # One <description> per language: Sparkle shows the one that matches the user's language.
    descriptions = ""
    for lang, text in split_languages(notes):
        attr = f' xml:lang="{lang}"' if lang else ""
        descriptions += f"      <description{attr}><![CDATA[\n{STYLE}\n{md_to_html(text)}\n      ]]></description>\n"
    return (
        f"    <item>\n"
        f"      <title>Mimir {version}</title>\n"
        f"{channel_line}"
        f"      <sparkle:version>{build_number}</sparkle:version>\n"
        f"      <sparkle:shortVersionString>{version}</sparkle:shortVersionString>\n"
        f"      <pubDate>{pub_date}</pubDate>\n"
        f"{descriptions}"
        f"      <enclosure\n"
        f"        url=\"{url}\"\n"
        f"        sparkle:edSignature=\"{signature}\"\n"
        f"        length=\"{length}\"\n"
        f"        type=\"application/octet-stream\"\n"
        f"        sparkle:minimumSystemVersion=\"{MIN_SYSTEM_VERSION}\"/>\n"
        f"    </item>\n"
    )


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--version", required=True)
    parser.add_argument("--build-number", required=True)
    parser.add_argument("--url", required=True)
    parser.add_argument("--signature", required=True)
    parser.add_argument("--length", required=True)
    parser.add_argument("--notes", required=True)
    parser.add_argument("--appcast", required=True)
    parser.add_argument("--date", default=None)
    parser.add_argument("--channel", default=None,
                        help="Sparkle channel for this item (e.g. beta). Omit for the default channel.")
    args = parser.parse_args()

    pub_date = args.date or datetime.datetime.utcnow().strftime(
        "%a, %d %b %Y %H:%M:%S +0000"
    )

    if not os.path.exists(args.appcast):
        print(f"ERROR: {args.appcast} not found", file=sys.stderr)
        sys.exit(1)

    content = open(args.appcast, encoding="utf-8").read()

    # Insert before the first existing <item>, or before </channel> if none
    marker = "<item>"
    fallback = "</channel>"
    insert_at = content.find(marker)
    if insert_at == -1:
        insert_at = content.find(fallback)
        if insert_at == -1:
            print("ERROR: could not find insertion point in appcast.xml", file=sys.stderr)
            sys.exit(1)

    new_item = build_item(
        args.version, args.build_number, args.url,
        args.signature, args.length, args.notes, pub_date, args.channel
    )
    updated = content[:insert_at] + new_item + "\n" + content[insert_at:]

    with open(args.appcast, "w", encoding="utf-8") as f:
        f.write(updated)

    print(f"appcast.xml → v{args.version} added")


if __name__ == "__main__":
    main()
