"""Build VIE1934 layout only, from the pinned Vietnamese Wikisource transcription.

Read docs/nguon-ban-dich.md for provenance, editorial decisions and licensing.
No network access and no writes to the Bible text or to user storage.
"""

import argparse
import bz2
from collections import Counter
from dataclasses import dataclass, field
from difflib import SequenceMatcher
from hashlib import sha256
import json
from pathlib import Path
import re
import unicodedata
from xml.etree import ElementTree

ROOT = Path(__file__).resolve().parents[1]
SCRIPTURE = ROOT / "assets/scripture"
LAYOUT = ROOT / "assets/layout/vie1934"
REVISION = "0f302f389ca3ff68c9cf80b3a4bd0015b6d1e63c8c56e8ba81b2cbc7998927ba"
DUMP_SHA256 = "c1b8e1b880fbd5027d7b511c1b0fa315f316f96a3768b4e79ab211a8afcc85cc"
PAGE = re.compile(r"Trang:Kinh Thanh Cuu Uoc Va Tan Uoc 1925\.pdf/(\d+)")
# PDF pages (not printed page numbers). Front matter and the NT index are omitted.
FIRST = {
    "GEN": 13, "EXO": 76, "LEV": 126, "NUM": 163, "DEU": 216,
    "JOS": 264, "JDG": 295, "RUT": 326, "1SA": 331, "2SA": 371,
    "1KI": 406, "2KI": 445, "1CH": 483, "2CH": 520, "EZR": 564,
    "NEH": 577, "EST": 596, "JOB": 606, "PSA": 649, "PRO": 756,
    "ECC": 792, "SNG": 802, "ISA": 809, "JER": 869, "LAM": 937,
    "EZK": 944, "DAN": 1005, "HOS": 1024, "JOL": 1034, "AMO": 1038,
    "OBA": 1046, "JON": 1048, "MIC": 1051, "NAM": 1057, "HAB": 1060,
    "ZEP": 1063, "HAG": 1066, "ZEC": 1068, "MAL": 1079,
    "MAT": 1089, "MRK": 1129, "LUK": 1153, "JHN": 1194, "ACT": 1227,
    "ROM": 1268, "1CO": 1287, "2CO": 1305, "GAL": 1317, "EPH": 1324,
    "PHP": 1331, "COL": 1336, "1TH": 1341, "2TH": 1345, "1TI": 1348,
    "2TI": 1353, "TIT": 1357, "PHM": 1359, "HEB": 1360, "JAS": 1374,
    "1PE": 1379, "2PE": 1384, "1JN": 1387, "2JN": 1392, "3JN": 1393,
    "JUD": 1394, "REV": 1396,
}


def read_pages(path):
    digest = sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    if digest.hexdigest() != DUMP_SHA256:
        raise ValueError("Unknown Wikisource archive. Review the snapshot before importing.")
    pages = {}
    with bz2.open(path) as stream:
        for _, node in ElementTree.iterparse(stream):
            if node.tag.endswith("}page"):
                match = PAGE.fullmatch(node.findtext("{*}title"))
                if match:
                    pages[int(match[1])] = node.findtext("{*}revision/{*}text")
                node.clear()
    if set(pages) != set(range(1, 1421)):
        raise ValueError("Incomplete transcription")
    return pages


def book_text(pages, book):
    start = FIRST[book]
    end = next((i for i in FIRST.values() if i > start), 1416)
    if book == "MAL":
        end = 1083
    parts = []
    for page in range(start, end):
        body = re.sub(r"<noinclude>.*?</noinclude>", "", pages[page], flags=re.S)
        parts.append(body.strip())
    # Page turns may interrupt prose or even a hyphenated name. Only nop
    # preserves a paragraph boundary across a page turn.
    text = " ".join(parts).replace("{{nop}}", "\n\n").replace("{{nct}} ", "-")
    text = re.sub(r"<ref\b[^>]*?/>|<ref\b.*?</ref>", "", text, flags=re.S)
    text = re.sub(r"<section [^>]*?>|{{(?:dropcap|cách|sp)\|[^}]*}}", "", text)
    text = re.sub(r"{{sic\|[^{}|]+\|([^{}|]+)}}", r"\1", text, flags=re.I)
    text = re.sub(r"{{sc\|([^{}]+)}}", r"\1", text)
    text = re.sub(r"{{nct}}\s*</poem>\s*<poem>\s*", "-", text)
    text = re.sub(r"(?:<sup>)?{{nhỏ\|\((?:Hi-gai-ôn. )?Sê[ -]la\)}}(?:</sup>)?", "", text)
    text = re.sub(r"{{(?:biên trái|không vào hàng)/[đc][^{}]*}}", "", text)
    text = re.sub(r"{{không vào hàng\|((?:[^{}]|{{[^{}]*}})*)}}", r"\1", text)
    text = text.replace("-{{tooltip|va|chữ thừa}}", "")
    return text


@dataclass
class PrintVerse:
    ref: str
    count: int
    heading: str = ""
    stanza: bool = False
    lines: list = field(default_factory=list)


VERSE = re.compile(r"{{tiết\|\|?(\d+)\|(\d+)(?: *- *(\d+))?(?:\|[^}]*)?}}")
# The pinned snapshot nests formatting templates up to four levels.
TEMPLATE = r"[^{}]"
for _ in range(4):
    TEMPLATE = r"(?:[^{}]|{{" + TEMPLATE + r"*}})"
BLOCKS = re.compile(r"({{g\|" + TEMPLATE + r"*}}|<poem>.*?</poem>)", re.S)


def source_verses(text):
    verses = []
    heading = ""
    for block in BLOCKS.split(text):
        if block.startswith("{{g|"):
            # Prefer the local heading over a book division. Three small
            # headings in the dump omit the closing bold delimiter.
            titles = re.findall(r"{{nhỏ\|'''([^{}]*?)(?:'''|}})", block, re.S)
            if not titles and block.startswith(("{{g|'''", "{{g|{{letter-spacing|")):
                titles = re.findall(r"'''([^{}]*?)'''", block, re.S)
            if titles:
                heading = " ".join(titles[0].split())
            continue
        if block.startswith("<poem>"):
            kind = "poetry"
            lines = block[6:-7].strip().splitlines()
        else:
            kind = "paragraph"
            lines = re.split(r"\n\s*\n", block)
        stanza = False
        for line in lines:
            line = " ".join(line.split())
            if not line:
                stanza = kind == "poetry"
                continue
            cursor = 0
            start = kind
            for match in VERSE.finditer(line):
                prefix = line[cursor:match.start()].strip()
                if prefix:
                    verses[-1].lines.append((start, prefix))
                    start = ""
                count = int(match[3] or match[2]) - int(match[2]) + 1
                verses.append(PrintVerse(f"{match[1]}:{match[2]}", count, heading, stanza and bool(start)))
                stanza = False
                heading = ""
                cursor = match.end()
            tail = line[cursor:].strip()
            if tail:
                verses[-1].lines.append((start, tail))
            stanza = False
    return verses


def words(text):
    normalized = unicodedata.normalize("NFD", text.lower().replace("đ", "d"))
    return re.findall(r"\w+", "".join(c for c in normalized if not unicodedata.combining(c)))


# The print transcription covers these pairs in one run without numbering the
# second verse, or places the latter in a footnote. Preserve both VPL labels.
UNNUMBERED = {
    "EXO": {"12:51"}, "1KI": {"6:38"}, "2KI": {"19:37"}, "2CH": {"35:27"},
    "JER": {"25:3", "30:3", "30:9", "43:3", "47:7"}, "AMO": {"1:15"},
    "1CO": {"3:23"}, "2CO": {"13:13"}, "1PE": {"2:24"},
}
INLINE_ONLY = {
    "MAT": {"17:21", "18:11", "23:14"},
    "MRK": {"7:16", "9:44", "9:46", "11:26", "15:28"},
    "LUK": {"17:36", "23:17"}, "ACT": {"8:37", "15:34", "24:7", "28:29"},
}
# Here VPL includes two numbered print verses in a single entry.
MERGED = {
    "1SA": {"20:43"}, "1KI": {"22:44"}, "MRK": {"9:51", "10:53"},
    "3JN": {"1:15"}, "REV": {"12:18"},
}


def reconcile(book, verses):
    """Resolve differing divisions before pairing verses in reading order."""
    merged = []
    for verse in verses:
        if verse.ref in MERGED.get(book, ()):
            if verse.heading or len(verse.lines) != 1:
                raise ValueError(f"Unexpected split: {book} {verse.ref}")
            kind, tail = verse.lines[0]
            if kind:
                merged[-1].lines.append((kind, tail))
            else:
                previous, body = merged[-1].lines[-1]
                merged[-1].lines[-1] = previous, body + " " + tail
            continue
        merged.append(verse)
        # Two unnumbered verses start separate blocks in the transcription.
        if (book, verse.ref) == ("2KI", "2:24"):
            merged.append(PrintVerse("2:25", 1, lines=verse.lines[1:]))
            verse.lines = verse.lines[:1]
        if (book, verse.ref) == ("PRO", "23:35"):
            merged.append(PrintVerse("24:1", 1, lines=verse.lines[3:]))
            verse.lines = verse.lines[:3]
        if (book, verse.ref) == ("JOB", "39:2"):
            # VPL 38:39 and 38:40 explicitly give the reverse print order.
            merged[-2], merged[-1] = merged[-1], merged[-2]
            merged[-2].heading, merged[-1].heading = merged[-1].heading, ""
    return merged


def pairs(book, verses, target):
    refs = list(target)
    index = 0
    for verse in reconcile(book, verses):
        if refs[index] in INLINE_ONLY.get(book, ()):
            index += 1
        end = index + verse.count
        if end < len(refs) and refs[end] in UNNUMBERED.get(book, ()):
            end += 1
        if end > len(refs):
            raise ValueError(f"Verse count mismatch in {book}")
        yield verse, refs[index:end]
        index = end
    if index != len(refs):
        raise ValueError(f"Incomplete mapping in {book}")


def alignment(verse, text):
    lines = [words(line) for kind, line in verse.lines]
    source = [word for line in lines for word in line]
    target = words(text)
    matcher = SequenceMatcher(None, source, target, autojunk=False)
    return lines, matcher


# A few eBible entries have encoding damage. They cannot pass lexical matching
# but were individually checked against their neighbours and pinned revision.
REVIEWED = {
    ("GEN", "40:12"), ("GEN", "40:18"), ("ISA", "55:8"), ("MAT", "6:10"),
}


def line_positions(book, verse, refs, target):
    """Project editorial breaks onto the actual VPL text, never its spelling."""
    key = book, refs[0]
    if key == ("JOB", "6:19"):
        # A stray line in the transcription belongs to no text in this verse.
        verse.lines = verse.lines[:2]
    text = " ".join(target[ref] for ref in refs)
    lines, matcher = alignment(verse, text)
    if matcher.ratio() < 0.60 and key not in REVIEWED:
        raise ValueError(f"Check verse mapping: {book} {verse.ref} -> {refs}")
    yield refs[0], 0, verse.lines[0][0]
    # HEB 10:7 joins both print breaks with hyphens. The reader can only
    # replace spaces, so keep this verse on one logical line.
    if len(lines) == 1 or key == ("HEB", "10:7"):
        return

    tokens = list(re.finditer(r"\w+", text))
    if len(tokens) != len(matcher.b):
        raise ValueError(f"Word boundaries differ in {key}")
    matching = {
        start + k: dest + k
        for start, dest, size in matcher.get_matching_blocks()
        for k in range(size)
    }
    cursor = len(lines[0])
    for i, line in enumerate(lines[1:], 1):
        kind, body = verse.lines[i]
        left = matching.get(cursor - 1, -2) + 1
        right = matching.get(cursor + 1, -2) - 1
        token = matching.get(cursor)
        cursor += len(line)
        # Wrapped lines in the scan, including two page turns mid-line.
        if (book, verse.ref, i) in {
            ("JOB", "3:4", 2), ("JOB", "40:20", 1), ("PSA", "32:11", 1),
        }:
            continue
        if key == ("MAT", "6:10"):
            # The VPL second line starts with "Cha", without the initial "Ý".
            token = left
        elif token is None and left == right:
            # Variant spelling of the initial word, both neighbours agree.
            token = left
        if token is None or token not in (left, right) or token <= 0:
            raise ValueError(f"Unresolved line: {key} {body}")
        pos = tokens[token].start()
        # Retain opening punctuation with the word. Do not split a compound.
        pos = text.rfind(" ", 0, pos) + 1
        if pos <= tokens[token - 1].start():
            raise ValueError(f"Not a word boundary: {key} {body}")
        if key == ("1SA", "20:42"):
            # Keep the embedded source label with the start of its paragraph.
            pos = text.index("20-43 ")
        for ref in refs:
            if pos < len(target[ref]):
                yield ref, pos, kind
                break
            pos -= len(target[ref]) + 1


def build_chapters(book, source, target):
    chapters = {}
    for verse, refs in pairs(book, source, target):
        for ref, pos, kind in line_positions(book, verse, refs, target):
            chapter, label = ref.split(":")
            rows = chapters.setdefault(chapter, [])
            if not kind:
                if rows:
                    continue
                kind = "paragraph"
            # The schema only places headings before verse numbers. In three
            # cases a heading starts mid-verse, so only keep the paragraph.
            heading = verse.heading if ref == refs[0] and pos == 0 and verse.lines[0][0] else ""
            if heading:
                if re.search(r"[{}<>\[\]|'\n]", heading):
                    raise ValueError(f"Invalid title: {book} {ref}")
                rows.append({"verse": label, "type": "heading", "text": heading})
            elif verse.stanza and pos == 0 and ref == refs[0] and rows:
                rows.append({"verse": label, "type": "blank_line"})
            row = {"verse": label, "type": kind}
            if pos:
                text = target[ref]
                if text[pos - 1] != " " or text[pos].isspace():
                    raise ValueError(f"Unsafe break: {book} {ref}")
                row["offset"] = len(text[:pos].encode("utf-16-le")) // 2
                row["anchor"] = " ".join(text[pos:].split(" ")[:3]).strip()
                row["indent"] = 1
            elif kind == "paragraph" and label != "1" and not heading:
                row["indent"] = 1
            rows.append(row)
    return chapters


def encode(document):
    """One marker per line keeps generated changes reviewable."""
    header = {key: value for key, value in document.items() if key != "chapters"}
    top = json.dumps(header, ensure_ascii=False, indent=2)[:-2]
    sections = []
    for chapter, rows in document["chapters"].items():
        body = ",\n".join("      " + json.dumps(row, ensure_ascii=False) for row in rows)
        sections.append(f'    "{chapter}": [\n{body}\n    ]')
    return (top + ',\n  "chapters": {\n' + ",\n".join(sections) + "\n  }\n}\n").encode()


def generate(pages):
    manifest = json.loads((SCRIPTURE / "manifest.json").read_bytes())
    edition = next(item for item in manifest["editions"] if item["id"] == "vie1934")
    if edition["revision"] != REVISION or [b["id"] for b in edition["books"]] != list(FIRST):
        raise ValueError("Review changed edition or book list")
    files = {}
    content = sha256()
    stats = Counter()
    for book in FIRST:
        payload = (SCRIPTURE / f"vie1934/{book}.json").read_bytes()
        content.update(book.encode("ascii"))
        content.update(payload)
        original = json.loads(payload)["chapters"]
        target = {
            chapter + ":" + verse["label"]: verse["text"]
            for chapter, values in original.items() for verse in values
        }
        text = book_text(pages, book)
        source = source_verses(text)
        if len(source) != text.count("{{tiết|") or any(not v.lines for v in source):
            raise ValueError(f"Unparsed verse marker in {book}")
        stats["source"] += len(source)
        stats["verses"] += len(target)
        chapters = build_chapters(book, source, target)
        header = {"version": 1, "edition": "vie1934", "revision": REVISION, "book": book}
        if book in {"GEN", "PSA", "JHN"}:
            path = ROOT / f"tool/layout_overrides/{book}.json"
            override = json.loads(path.read_bytes())
            curated = override.pop("chapters")
            if override != header or set(curated) != {"23" if book == "PSA" else "1"}:
                raise ValueError(f"Unexpected override for {book}")
            chapters.update(curated)
        if chapters.keys() != original.keys():
            raise ValueError(f"Missing chapter in {book}")
        for chapter, rows in chapters.items():
            if rows[0]["verse"] != "1":
                raise ValueError(f"Missing first verse in {book} {chapter}")
            stats["chapters"] += 1
            stats.update(row["type"] for row in rows)
            stats["anchors"] += sum("offset" in row for row in rows)
        files[f"{book}.json"] = encode({**header, "chapters": chapters})
    if content.hexdigest() != REVISION:
        raise ValueError("Bible content drifted from its declared revision")
    if (stats["chapters"], stats["verses"], stats["source"]) != (1189, 31102, 31052):
        raise ValueError(f"Incomplete corpus: {stats}")
    return files, stats


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    files, stats = generate(read_pages(args.archive))
    if args.check:
        actual = {path.name: path.read_bytes() for path in LAYOUT.glob("*.json")}
        changed = [name for name in actual.keys() | files.keys() if actual.get(name) != files.get(name)]
        if changed:
            raise SystemExit("Layout mismatch: " + ", ".join(sorted(changed)))
    else:
        LAYOUT.mkdir(parents=True, exist_ok=True)
        for name, data in files.items():
            (LAYOUT / name).write_bytes(data)
    print("Verified" if args.check else "Generated", len(files), "books:", dict(stats))


if __name__ == "__main__":
    main()
