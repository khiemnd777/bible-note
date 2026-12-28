"""G3 read-only VIE1934 text audit. Writes a standalone editorial list only."""

import argparse
from collections import Counter
from difflib import SequenceMatcher
from hashlib import sha256
import json
from pathlib import Path
import re
import unicodedata

import import_layout as layout
import import_scripture as scripture


HERE = Path(__file__).resolve().parent
OUTPUT = layout.ROOT / "output/g3/vie1934.html"
# The print volume puts these readings in footnotes. Pages refer to the
# scan, not the printed page numbers. Mark 9:44 and 9:46 share one note.
NOTES = {
    "MAT": {"17:21": 1110, "18:11": 1111, "23:14": 1118},
    "MRK": {"7:16": 1138, "9:44": 1141, "9:46": 1141, "11:26": 1144, "15:28": 1151},
    "LUK": {"17:36": 1181, "23:17": 1190},
    "ACT": {"8:37": 1238, "15:34": 1249, "24:7": 1261, "28:29": 1267},
}
# Direction is VPL -> 1925. Keep variants visible without treating them
# as corruption or silently making them equivalent across the corpus.
VARIANTS = {
    ("điều", "đều"), ("nhân", "nhơn"), ("chân", "chơn"),
    ("đang", "đương"), ("đàn", "đờn"), ("này", "nầy"), ("nầy", "này"),
    ("nhất", "nhứt"), ("cộng", "cọng"), ("tem", "têm"), ("chính", "chánh"),
    ("dắt", "dắc"), ("chỗi", "chổi"), ("ủi", "ủy"), ("bản", "bổn"),
    ("đĩa", "dĩa"), ("đường", "đàng"), ("kỵ", "kị"), ("khỏe", "khoẻ"),
}
# Embedded cross-numberings in VPL are metadata, not extra Bible words.
NUMBER = re.compile(r"(?<!\w)\(?\d+[-:] *\d+\)?(?!\w)")
# Keep decomposed Vietnamese tone marks attached until after tokenization.
# Normalizing the entire string first would shift the positions in the report.
WORD = re.compile(r"\w[\w\u0300-\u036f]*")
LEGACY = re.compile(
    r"\b(?:[AEO][âùáéïê]\w*|U[ùû]\w*|ỗch|ỗt|ỳ|ù|ã|è|ĩ|ì)\b"
    r"|[ðÞÌÒ]|\b[kK]”|hu”nh|NGƯùI|RẵT|DĂN|THù|CHúA|BIôT|\ufffd"
)
REPEAT = re.compile(r"\b\w*([^\W\d_])\1{2,}\w*\b")
NEGATION = {"chớ", "không", "chẳng", "đừng", "chưa"}
# Short observations concern the named fragments only. They never authorize
# edits, even where a scan verifies the 1925 reading.
OBSERVATIONS = {
    "GEN 13:3": "Ảnh in có thêm đoạn mô tả nơi đóng trại trước khi nhắc đến A-hi.",
    "GEN 40:12": "Ảnh in có cụm “Ý-nghĩa chiêm-bao”. Đề nghị kiểm tra lại dấu trên cả lời giải.",
    "GEN 40:18": "Có cùng dạng hỏng chữ với câu 12. Đối chiếu cả câu.",
    "EXO 16:3": "Ảnh in có thêm cụm chỉ cả đoàn dân ngay sau “đồng vắng nầy”.",
    "LEV 17:2": "Ảnh in nhắc đến A-rôn và các con trai trước khi nói đến cả dân.",
    "NUM 7:37": "Đề xuất đọc “thánh” ở chỗ lặp chữ h.",
    "DEU 3:6": "Đề xuất đọc “con” ở chỗ lặp chữ n.",
    "JOS 1:17": "Ảnh in chỉ ghi một lần “trong mọi việc”. Đối chiếu phần lặp trước tên Môi-se.",
    "JOS 7:18": "Ảnh in ghi “Cạt-mi” và có thêm đoạn gia phả trước cụm “bị chỉ”.",
    "JDG 7:11": "Ảnh in mở đầu bằng “Ngươi” và có cụm “có sức-mạnh” ở chỗ lặp chữ ó.",
    "1SA 16:2": "Ảnh in ghi “Làm sao tôi đi” và “theo ngươi”. Đề nghị xử lý cả ba chỗ chữ biến dạng.",
    "1KI 20:5": "Ảnh in có thêm lời dẫn về việc sai sứ trước yêu cầu đưa bạc.",
    "1CH 6:72": "Ảnh in có thêm thành Đô-bê-rát với địa hạt ở cuối câu.",
    "1CH 12:20": "Ảnh in có hai tên Giô-xa-bát. Kiểm tra các tên ở giữa trước khi quyết định.",
    "1CH 15:2": "Ảnh in có thêm lời giải thích về việc chọn người khiêng hòm.",
    "EZR 7:11": "Ảnh in dùng “Đức Giê-hô-va”. Cần đối chiếu cách dịch danh xưng trong ấn bản đích.",
    "NEH 1:11": "Ảnh in có cả “kẻ tôi-tớ” và “các tôi-tớ” ở hai vế tương tự.",
    "PSA 68:8": "Ảnh in tách địa danh thành “Si-na-i”. Cần xem chính tả riêng, không suy ra thiếu một chữ.",
    "PSA 106:47": "Ảnh in không lặp “úa” và kết bằng “sự ngợi-khen Chúa”.",
    "ISA 55:8": "Ảnh in có hai vế nói về ý tưởng và đường lối. Đề nghị rà lại toàn bộ dấu sau lời dẫn.",
    "JER 18:18": "Ảnh in cũng ghi “không-ngoan” ở lần thứ hai. Đây có thể là lỗi in năm 1925. Đề nghị giữ “khôn ngoan” của VIE1934.",
    "EZK 33:17": "Ảnh in có “đường” và chữ “không” trước “bằng-phẳng” trong vế cuối. Đối chiếu kỹ vì có thể đảo nghĩa.",
    "MAT 6:10": "Ảnh in bắt đầu vế sau bằng “Ý Cha”. Đề nghị đối chiếu cả vế vì có nhiều dấu bị hỏng.",
    "MRK 3:22": "Ảnh in có “nhờ phép” và “trừ”. VIE1934 có hai chuỗi ký tự lặp ở các vị trí này.",
    "JHN 19:19": "Cần so các chữ “NGƯỜI”, “RÉT” và “DÂN” trong dòng in hoa với ảnh.",
    "ACT 17:23": "Ảnh in ghi “Thờ Chúa Không Biết”. Đề nghị kiểm tra dấu và giữ quy ước viết hoa của VIE1934.",
    "1CO 10:19": "Ảnh in kết câu hỏi bằng “chăng”. Đề nghị xem lại dấu hỏi trên chữ “chẳng”.",
    "2CO 13:2": "Ảnh in dùng “chẳng”, VIE1934 dùng “không”. Cả hai đều phủ định. Đề nghị giữ VIE1934.",
    "GAL 4:31": "Ảnh in lặp “con-cái của” ở vế cuối, trước “người nữ tự-chủ”.",
    "1TH 2:19": "Ảnh in ghi “há chẳng phải”. Đề nghị xem xét “chẳng” thay cho “chằng”.",
    "1KI 11:2": "Kiểm tra lời cấm. Bản in có “chớ đi lại” trước “giao-thông”.",
    "1KI 11:1": "Ảnh in ghi “nữ Mô-áp, Am-môn” ở chỗ VIE1934 chỉ có “n”. Đọc tiếp trang 424.",
    "1CH 25:3": "Ảnh in nêu sáu tên. VIE1934 chỉ còn hai tên trước cụm “sáu người”.",
    "2SA 12:6": "Ảnh in có cả một vế giữa “con” và “không”. Chỉ thêm khoảng trắng sẽ vẫn thiếu chữ.",
    "2SA 10:19": "Ảnh in chỉ có một lần “thấy mình bị Y-sơ-ra-ên”. VIE1934 lặp cụm này.",
    "JOB 29:23": "Ảnh in kết câu bằng “hứng mưa muộn”. VIE1934 có đoạn rất giống đuôi câu 25.",
    "JOB 29:25": "Ảnh in ghi “Ở” và “giữa”. So thêm phần cuối câu 23.",
    "JHN 17:12": "Ảnh in có hai lần “gìn-giữ họ”. So phần bị ngắt giữa hai lần trước khi quyết định.",
    "PSA 2:8": "Ảnh in chuyển thẳng sang câu 9 sau “của-cải.”. Đề nghị xem xét bỏ chữ “vãi”.",
    "GEN 2:1": "Ảnh in ghi “Ấy”. Đề nghị xem xét thay “Aáy” ở đầu câu.",
    "GEN 2:4": "Ảnh in ghi “Ấy”. Đề nghị xem xét thay “Aáy” ở đầu câu.",
    "1KI 14:20": "Cụm cuối nằm ở tiêu đề trước câu 21 trong bản chép. Kiểm tra nguy cơ hiển thị hai lần.",
    "2CH 9:28": "Cụm cuối nằm ở tiêu đề trước câu 29 trong bản chép. Kiểm tra nguy cơ hiển thị hai lần.",
    "HAB 3:19": "Bản chép đặt chỉ dẫn nhạc ngoài thân câu. Giữ để duyệt riêng về bố cục.",
    "JOB 6:19": "Giữ nguyên khi xét cụm này. Dòng rời “sự chiến-trận sao?” chỉ xuất hiện trong bản chép. Ảnh in sang câu 20 ở cột phải.",
    "MAT 7:29": "Bản chép lặp “chở không giống”. Ảnh in và VIE1934 đều không có cụm lặp này.",
}
# References for which a human-readable fragment was also inspected in a
# scan. This is distinct from the automated full-corpus comparison.
SCANS = {
    "GEN 2:1": 14, "GEN 2:4": 14, "GEN 13:3": 24, "GEN 40:12": 60, "GEN 40:18": 60,
    "EXO 16:3": 95, "LEV 17:2": 146, "NUM 7:37": 174, "DEU 3:6": 220,
    "JOS 1:17": 265, "JOS 7:18": 271, "JDG 7:11": 305, "1SA 16:2": 350,
    "2SA 10:19": 382, "2SA 12:6": 384, "1KI 14:20": 430,
    "1KI 11:1": 423, "1KI 11:2": 424, "1KI 20:5": 438, "1CH 6:72": 491,
    "1CH 12:20": 498, "1CH 15:2": 501, "1CH 25:3": 512, "2CH 9:28": 530,
    "EZR 7:11": 571, "NEH 1:11": 577, "JOB 6:19": 611, "JOB 29:23": 633,
    "JOB 29:25": 633, "PSA 2:8": 649, "PSA 68:8": 694, "PSA 106:47": 728,
    "ISA 55:8": 858, "JER 18:18": 890, "EZK 33:17": 983, "HAB 3:19": 1062,
    "MAT 6:10": 1095, "MAT 7:29": 1097, "MRK 3:22": 1132, "JHN 17:12": 1219,
    "JHN 19:19": 1222, "ACT 17:23": 1251, "1CO 10:19": 1296, "2CO 13:2": 1316,
    "GAL 4:31": 1321, "1TH 2:19": 1342,
}
LABELS = {
    "meaning": "Phủ định hoặc đoạn dài",
    "missing": "Ít chữ hơn bản chép",
    "extra": "Nhiều chữ hơn bản chép",
    "repeat": "Ký tự lặp bất thường",
    "encoding": "Dấu hiệu lỗi mã hóa",
    "other": "Khác chữ hoặc dấu",
    "variant": "Biến thể thường gặp",
    "number": "Số câu trong thân bài",
    "footnote": "Đối chiếu chú thích",
    "group": "Đối chiếu theo nhóm",
    "source": "Nghi vấn từ nguồn 1925",
    "editorial": "Tiêu đề hoặc chỉ dẫn",
}
# These cases have a specific reason for review independent of length.
FOCUS = {
    "PSA 2:8", "1KI 11:1", "1KI 11:2", "1CH 25:3", "2SA 12:6", "2SA 10:19",
    "JOB 29:23", "JHN 17:12", "JHN 19:19", "ACT 17:23",
    *(f"{book} {ref}" for book, ref in layout.REVIEWED),
}


def footnote(raw, ref):
    verse = ref.split(":")[1]
    if ref in ("9:44", "9:46"):
        verse = "44 và 46"
    notes = re.findall(r"<ref\b[^>/]*>(.*?)</ref>", raw, re.S)
    if ref == "24:7":
        note, = (s for s in notes if s.startswith("Có bản cũ thêm rằng:"))
        return note.split(": ", 1)[1].split(" 7 ", 1)[1].split(" 8 ", 1)[0]
    if ref == "7:16":
        note, = (s for s in notes if s.startswith("Câu 16:"))
        return note.split(": ", 1)[1].split(" Câu nầy")[0]
    note, = (s for s in notes if f"câu {verse} rằng:" in s)
    return note.split("rằng: ", 1)[1]


def comparisons(book, pages, target):
    """Yield every VPL label exactly once, retaining bridge-level uncertainty."""
    source = layout.source_verses(layout.book_text(pages, book))
    first = layout.FIRST[book]
    end = next((n for n in layout.FIRST.values() if n > first), 1416)
    markers = [(n, f"{m[1]}:{m[2]}") for n in range(first, end)
               for m in layout.VERSE.finditer(pages[n])]
    if [ref for _, ref in markers] != [v.ref for v in source]:
        raise ValueError(f"Unmatched source pages in {book}")

    # Keep occurrence identity, as some labels repeat or appear out of order.
    starts = {id(v): page for v, (page, _) in zip(source, markers)}
    page_by_ref = dict((ref, page) for page, ref in markers)
    notes = NOTES.get(book, {})
    if set(notes) != layout.INLINE_ONLY.get(book, set()):
        raise ValueError(f"Unaccounted notes for {book}")
    used = set()
    for verse, refs in layout.pairs(book, source, target):
        page = starts.get(id(verse))
        if page is None:
            # G2 splits two unnumbered blocks from the previous print verse.
            if (book, verse.ref) not in {("2KI", "2:25"), ("PRO", "24:1")}:
                raise ValueError(f"Unknown source location {book} {verse.ref}")
            page = page_by_ref[{"2KI": "2:24", "PRO": "23:35"}[book]]
        body = " ".join(line for _, line in verse.lines)
        origin = "body"
        if book == "ACT" and refs[0] in {"24:6", "24:8"}:
            # The footnote on 24:6 also contains the end of 6 and start of 8.
            note, = re.findall(r"<ref>Có bản cũ thêm rằng: (.*?)</ref>", pages[1261])
            tail, _, head = re.split(r" [78] ", note)
            body = body + " " + tail if refs[0] == "24:6" else head + " " + body
            origin = "mixed"
        if used.intersection(refs) or not body.strip():
            raise ValueError(f"Ambiguous pairing {book} {refs}")
        used.update(refs)
        yield refs, body, page, origin, verse.ref
    for ref, page in notes.items():
        if ref in used:
            raise ValueError(f"Repeated footnote {book} {ref}")
        used.add(ref)
        yield [ref], footnote(pages[page], ref), page, "note", ref
    if used != set(target):
        raise ValueError(f"Incomplete coverage for {book}")


def tokens(text, omit_numbers=False):
    # Only mask the number labels. Offsets always point to unmodified text.
    if omit_numbers:
        text = NUMBER.sub(lambda m: " " * len(m[0]), text)
    return list(WORD.finditer(text))


def span(text, tokens, start, end):
    if start == end:
        i = tokens[start].start() if start < len(tokens) else len(text)
        return [i, i]
    left, right = tokens[start].start(), tokens[end - 1].end()
    if text[right:right+1] == "”" and text[right-1:right] in ("k", "K"):
        right += 1
    return [left, right]


def differences(a, b):
    """Token diff preserves accents, raw spellings, punctuation and positions."""
    left = tokens(a, True)
    right = tokens(b)
    av, bv = [[unicodedata.normalize("NFC", m[0]).casefold() for m in side]
              for side in (left, right)]
    changes = []
    for op, i, j, u, v in SequenceMatcher(None, av, bv, autojunk=False).get_opcodes():
        if op == "equal":
            continue
        x = span(a, left, i, j)
        y = span(b, right, u, v)
        fragment = a[x[0]:x[1]]
        tags = []
        if LEGACY.search(fragment):
            tags.append("encoding")
        if op == "insert":
            tags.append("missing")
        elif op == "delete":
            tags.append("extra")
        elif not tags:
            if j-i == v-u == 1 and (av[i], bv[u]) in VARIANTS:
                tags.append("variant")
            elif j-i != v-u:
                tags.append("missing" if j-i < v-u else "extra")
            else:
                tags.append("other")
        if ("encoding" not in tags and
                (max(j-i, v-u) >= 3 or NEGATION.intersection(av[i:j] + bv[u:v]))):
            tags.append("meaning")
        changes.append((x, y, tags))
    return changes


def priority(key, tags):
    if key in FOCUS or tags.intersection({"meaning", "repeat"}):
        return 1
    if tags.intersection({"missing", "extra", "encoding"}):
        return 2
    if "other" in tags:
        return 3
    return 4


def assess(book, refs, target, comparison, page, origin, printed):
    key = book + " " + refs[0]
    text = " ".join(target[ref] for ref in refs)
    if re.search(r"\d", NUMBER.sub("", text)):
        raise ValueError(f"Unknown numeric label at {key}")
    changes = differences(text, comparison)
    tags = {tag for _, _, labels in changes for tag in labels}
    extras = []
    for pattern, tag in ((NUMBER, "number"), (LEGACY, "encoding"), (REPEAT, "repeat")):
        for match in pattern.finditer(text):
            tags.add(tag)
            extras.append(list(match.span()))
    if origin != "body":
        tags.add("footnote")
    if len(refs) > 1:
        tags.add("group")
    if key in ("JOB 6:19", "MAT 7:29", "JER 18:18"):
        tags.discard("missing")
        tags.add("source")
    if key in ("1KI 14:20", "2CH 9:28", "HAB 3:19"):
        tags.discard("extra")
        tags.add("editorial")
    if key in SCANS and page != SCANS[key]:
        raise ValueError(f"Review the cited scan for {key}")
    if not tags:
        return None
    # JS rendering uses Unicode code points via Array.from, not UTF-16 slices.
    return {
        "id": key, "refs": refs, "printed": printed, "page": page, "origin": origin,
        "a": text, "b": comparison, "diff": changes, "extra": extras,
        "tags": [tag for tag in LABELS if tag in tags],
        "priority": priority(key, tags), "note": OBSERVATIONS.get(key, ""),
        "scan": key in SCANS,
    }


def audit(archives, pages):
    edition, files = scripture.load_edition(archives, scripture.EDITIONS[0])
    manifest = json.loads((layout.SCRIPTURE / "manifest.json").read_bytes())
    match, = (e for e in manifest["editions"] if e["id"] == "vie1934")
    if (edition != match or edition["revision"] != layout.REVISION or
            [book["id"] for book in edition["books"]] != list(layout.FIRST)):
        raise ValueError("Different edition, book order or revision")
    stats = Counter()
    totals = Counter()
    by_priority = Counter()
    by_book = {}
    rows = []
    for book in edition["books"]:
        code = book["id"]
        path = f"vie1934/{code}.json"
        if files[path] != (layout.SCRIPTURE / path).read_bytes():
            raise ValueError(f"Packaged text differs from the publisher archive in {code}")
        chapters = json.loads(files[path])["chapters"]
        target = {}
        for chapter, verses in chapters.items():
            for i, item in enumerate(verses, 1):
                if item["label"] != str(i) or not item["text"].strip():
                    raise ValueError(f"Missing, repeated or empty verse in {code} {chapter}:{i}")
                target[f"{chapter}:{i}"] = item["text"]
        stats["chapters"] += len(chapters)
        stats["verses"] += len(target)
        summary = {"name": book["name"], "verses": len(target), "units": 0, "changed": 0}
        by_book[code] = summary
        for refs, ref_text, page, origin, printed in comparisons(code, pages, target):
            row = assess(code, refs, target, ref_text, page, origin, printed)
            stats["units"] += 1
            summary["units"] += 1
            stats[origin] += 1
            if len(refs) > 1:
                stats["groupVerses"] += len(refs)
            if row:
                if row["diff"]:
                    stats["changed"] += 1
                    stats["affectedLabels"] += len(refs)
                    stats["fragments"] += len(row["diff"])
                    summary["changed"] += 1
                totals.update(row["tags"])
                by_priority[row["priority"]] += 1
                rows.append(row)
    codes = {row["id"] for row in rows}
    if (stats["verses"], stats["chapters"], stats["note"]) != (31102, 1189, 14):
        raise ValueError(f"Incomplete text audit {stats}")
    if len(codes) != len(rows) or not (SCANS.keys() | OBSERVATIONS.keys()) <= codes:
        raise ValueError("Duplicate review keys or missing editorial evidence")
    # Scan-checked records first in each priority. Keep the remaining order canonical.
    first = ["1KI 11:2", "EZK 33:17", "JOB 29:23", "JHN 17:12", "PSA 2:8", "2SA 10:19"]
    rank = {key: i for i, key in enumerate(first)}
    rows.sort(key=lambda r: (r["priority"], rank.get(r["id"], len(rank)), not r["scan"]))
    return {
        "revision": layout.REVISION, "snapshot": layout.DUMP_SHA256,
        "stats": stats, "totals": totals, "priorities": by_priority,
        "labels": LABELS, "books": by_book, "rows": rows,
    }


def render(data):
    template = (HERE / "vie1934_review.html").read_text(encoding="utf-8")
    if template.count("<!--AUDIT_DATA-->") != 1:
        raise ValueError("Invalid review template")
    payload = json.dumps(data, ensure_ascii=False, separators=(",", ":"))
    return template.replace("<!--AUDIT_DATA-->", payload.replace("<", "\\u003c")).encode()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archives", type=Path, help="Directory of pinned eBible ZIPs")
    parser.add_argument("snapshot", type=Path, help="Pinned Wikisource pages-articles.xml.bz2")
    parser.add_argument("--check", action="store_true", help="Compare without writing")
    args = parser.parse_args()
    data = audit(args.archives, layout.read_pages(args.snapshot))
    payload = render(data)
    if args.check:
        if not OUTPUT.exists() or OUTPUT.read_bytes() != payload:
            raise SystemExit(f"Review file missing or changed: {OUTPUT}")
    else:
        OUTPUT.parent.mkdir(parents=True, exist_ok=True)
        OUTPUT.write_bytes(payload)
    for field in ("stats", "priorities", "totals"):
        print(field, dict(data[field]))
    print(OUTPUT, sha256(payload).hexdigest())


if __name__ == "__main__":
    main()
