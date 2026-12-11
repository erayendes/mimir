#!/usr/bin/env python3
"""Self-check for gen_appcast_item.py: python3 script/test_gen_appcast_item.py"""
import xml.dom.minidom
from gen_appcast_item import build_item, md_to_html, split_languages

NOTES = "#### Fixes\n- One **bold** fix\n\n---\n\n#### Düzeltmeler\n- Bir düzeltme\n"

assert [lang for lang, _ in split_languages(NOTES)] == ["en", "tr"]
assert split_languages("- only one") == [(None, "- only one")]
assert md_to_html("#### Fixes\n- One **bold** fix") == "<h4>Fixes</h4>\n<ul>\n<li>One <b>bold</b> fix</li>\n</ul>"

item = build_item("9.9", "1", "https://example.com/M.zip", "sig", "1", NOTES, "now", "beta")
doc = xml.dom.minidom.parseString(f'<rss xmlns:sparkle="s">{item}</rss>')
found = {d.getAttribute("xml:lang"): d.firstChild.data for d in doc.getElementsByTagName("description")}
assert set(found) == {"en", "tr"}
assert "Düzeltmeler" in found["tr"] and "Düzeltmeler" not in found["en"]
assert item.count("<hr>") == 0
one = build_item("9.9", "1", "u", "s", "1", "- only one", "now")
assert one.count("<description>") == 1 and "xml:lang" not in one
print("ok")
