"""Rebuild offline Scripture assets from the pinned eBible VPL and USFX archives."""

import argparse
from dataclasses import dataclass
from hashlib import sha256
from html.parser import HTMLParser
import json
from pathlib import Path
import re
from xml.etree import ElementTree
from zipfile import ZipFile


@dataclass(frozen=True)
class Edition:
    id: str
    source_id: str
    name: str
    short_name: str
    language: str
    text_sha256: str
    notice_sha256: str
    names_sha256: str
    book_name_field: str = "short"


EDITIONS = (
    Edition(
        "vie1934", "vie1934", "Kinh Thánh (VIE1934)", "VIE1934", "vi",
        "92f55f4ba3b4baecafdc33eed87995946e06e5901cef5533104b405e599472fd",
        "5e1f459b904964cc7ed77c445f8d5ef884007bd7713c79c29a6765929bc322df",
        "e2a85bbf06a2804ecf081c56e7ed07135893099c6aabea1bb4acff55d56c61c9",
        book_name_field="long",
    ),
    Edition(
        "ovcb", "vieovcb", "Biblica® Thiên Ban Kinh Thánh Hiện Đại™", "OVCB", "vi",
        "e5fa68ef919288c7e087357cfe33c27df3c3c70931e77b9a81dbde9c7dd9a304",
        "b0c81dd1963c811f693f61047b31cacc5fb541864c817f839329568d92bf06be",
        "db70ad1844484e727ed1912685907b5086ebce6e1554f24e1e51ed8a5f9f3fa5",
    ),
    Edition(
        "web", "eng-web", "World English Bible Classic", "WEB", "en",
        "e8bbd3b11f530407d48fdb3c18343787eac27ad97afbb164b0423249e0def0d1",
        "4dc30ba1fb3bb89a69b12a676a648a8aea837e6b8541c66d747299a17b55b402",
        "87cd62b0430f3f78baab3cf3364a920cf3efc81e009fed086bfdfea70eac0a0f",
    ),
)


class NoticeParser(HTMLParser):
    """Read the publisher's copyright and license section after the archive introduction."""

    def __init__(self):
        super().__init__()
        self.in_notice = False
        self.fragments = []

    def handle_starttag(self, tag, attrs):
        if tag == "h1":
            self.in_notice = True
        if self.in_notice and tag in {"h1", "h2", "p", "li", "br"}:
            self.fragments.append("\n")

    def handle_data(self, data):
        if self.in_notice:
            # HTML source line wraps are spaces; block boundaries are inserted above.
            self.fragments.append(re.sub(r"\s+", " ", data.replace("\u202a", "")))

    def notice(self):
        return "\n\n".join(
            line.strip() for line in "".join(self.fragments).splitlines() if line.strip()
        )


def checked_member(archive, member, digest):
    raw = archive.read(member)
    if sha256(raw).hexdigest() != digest:
        raise ValueError(f"Source changed: {member}. Review the upstream revision before importing.")
    return raw


def as_json(value):
    return (json.dumps(value, ensure_ascii=False, separators=(",", ":")) + "\n").encode()


def source_references(usfx):
    """Keep the publisher's book/chapter order and the displayed label of a verse bridge."""
    references = []
    for book in usfx.findall("book"):
        for verse in book.iter("v"):
            book_id, chapter, _ = verse.attrib["bcv"].split(".")
            if book_id != book.attrib["id"]:
                raise ValueError(f"Invalid book in {verse.attrib}")
            references.append((book_id, chapter, verse.attrib["id"]))
    return references


def load_edition(archives, edition):
    stem = edition.source_id
    with ZipFile(archives / f"{stem}_vpl.zip") as vpl:
        verses = ElementTree.fromstring(checked_member(vpl, f"{stem}_vpl.xml", edition.text_sha256))
        notice = NoticeParser()
        notice.feed(checked_member(vpl, f"{stem}_about.htm", edition.notice_sha256).decode("utf-8-sig"))
        notice.close()

    with ZipFile(archives / f"{stem}_usfx.zip") as usfx:
        names_xml = checked_member(usfx, "BookNames.xml", edition.names_sha256)
        names = {e.attrib["code"]: e.attrib[edition.book_name_field] for e in ElementTree.fromstring(names_xml)}
        document = ElementTree.fromstring(usfx.read(f"{stem}_usfx.xml"))
        expected = source_references(document)
        # Breaks are presentation metadata. Keep them outside the hashed verse text.
        breaks = {}
        for book in document.findall("book"):
            for paragraph in book:
                verse = paragraph.find("v")
                if verse is None:
                    continue
                code, chapter, _ = verse.attrib["bcv"].split(".")
                starts = breaks.setdefault(code, {}).setdefault(chapter, [])
                starts.append(verse.attrib["id"])

    by_book = {}
    actual = []
    for verse in verses:
        if verse.tag != "v" or len(verse) > 0:
            raise ValueError(f"Unsupported verse element: {verse.tag}")
        book, chapter, label = (verse.attrib[key] for key in ("b", "c", "v"))
        if not re.fullmatch(r"[0-9A-Z]{3}", book) or not chapter.isdecimal() or not label:
            raise ValueError(f"Invalid verse reference: {verse.attrib}")
        actual.append((book, chapter, label))
        rows = by_book.setdefault(book, {}).setdefault(chapter, [])
        # Empty body rows occur in the source when a reference only has an editorial note.
        rows.append({"label": label, "text": (verse.text or "").strip()})

    if actual != expected or len(set(actual)) != len(actual):
        raise ValueError(f"Duplicate references, or VPL does not match USFX for {stem}")

    books = []
    files = {}
    content_hash = sha256()
    for book, chapters in by_book.items():
        info = {"id": book, "name": names[book], "chapters": [int(c) for c in chapters]}
        starts = {c: labels[1:] for c, labels in breaks[book].items() if len(labels) > 1}
        if starts:
            info["paragraphs"] = starts
        books.append(info)
        payload = as_json({"chapters": chapters})
        files[f"{edition.id}/{book}.json"] = payload
        content_hash.update(book.encode("ascii"))
        content_hash.update(payload)

    metadata = {
        "id": edition.id,
        "name": edition.name,
        "shortName": edition.short_name,
        "language": edition.language,
        "revision": content_hash.hexdigest(),
        "notice": notice.notice(),
        "source": f"https://ebible.org/Scriptures/details.php?id={stem}",
        "books": books,
    }
    print(f"{edition.short_name}: {len(books)} books, "
          f"{sum(len(b['chapters']) for b in books)} chapters, {len(actual)} verse entries")
    return metadata, files


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archives", type=Path, help="Directory with *_vpl.zip and *_usfx.zip for each edition")
    parser.add_argument("--output", type=Path, default=Path(__file__).resolve().parents[1] / "assets/scripture")
    parser.add_argument("--check", action="store_true", help="Compare packaged assets without writing")
    args = parser.parse_args()
    editions = []
    files = {}
    for edition in EDITIONS:
        metadata, books = load_edition(args.archives, edition)
        editions.append(metadata)
        files.update(books)
    files["manifest.json"] = as_json({"defaultEditionId": "vie1934", "editions": editions})
    if args.check:
        actual = {file.relative_to(args.output).as_posix() for file in args.output.rglob("*.json")}
        if actual != set(files):
            raise SystemExit(f"File list mismatch: {sorted(actual.symmetric_difference(files))}")
    for name, data in files.items():
        path = args.output / name
        if args.check:
            if path.read_bytes() != data:
                raise SystemExit(f"Content mismatch: {name}")
        elif not path.is_file() or path.read_bytes() != data:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
    print(f"{'Verified' if args.check else 'Generated'} {len(files)} assets.")


if __name__ == "__main__":
    main()
