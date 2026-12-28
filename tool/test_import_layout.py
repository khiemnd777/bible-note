"""Small regression cases for the layout importer, independent of the dump."""

import unittest

from import_layout import book_text, build_chapters, source_verses


class LayoutImportTest(unittest.TestCase):
    def test_prose_flows_across_pages_except_explicit_paragraphs(self):
        # The two-page OBA range also exercises noinclude headers and refs.
        pages = {
            1046: "<noinclude>Title</noinclude>{{tiết|1|1}}Một dòng\ndài.",
            1047: "{{tiết|1|2}}Tiếp theo.<ref>Ghi chú</ref>\n\n{{tiết|1|3}}Đoạn mới.",
        }
        target = {"1:1": "Một dòng dài.", "1:2": "Tiếp theo.", "1:3": "Đoạn mới."}

        def starts():
            source = source_verses(book_text(pages, "OBA"))
            return [r["verse"] for r in build_chapters("OBA", source, target)["1"]]

        self.assertEqual(starts(), ["1", "3"])
        pages[1046] += "{{nop}}"
        self.assertEqual(starts(), ["1", "2", "3"])

    def test_poem_preserves_utf16_offsets_and_stanzas_in_a_bridge(self):
        source = source_verses(
            "<poem>\n{{tiết|1|1-2}}Dòng đầu\nDòng hai\nDòng ba\n\n{{tiết|1|3}}Dòng cuối\n</poem>"
        )
        target = {"1:1": "Dòng đầu 📖 Dòng hai", "1:2": "Dòng ba", "1:3": "Dòng cuối"}
        rows = build_chapters("PSA", source, target)["1"]
        self.assertEqual([r["verse"] for r in rows], ["1", "1", "2", "3", "3"])
        self.assertEqual(rows[1]["offset"], 12)
        self.assertEqual(rows[1]["anchor"], "Dòng hai")
        self.assertEqual(rows[-2]["type"], "blank_line")
        self.assertEqual(rows[-1]["type"], "poetry")

    def test_unrelated_verse_or_unsafe_compound_split_stops_import(self):
        for text, error in [
            ("Không cùng nội dung.", "Check verse mapping"),
            ("Dòng đầu-dòng hai", "Not a word boundary"),
        ]:
            with self.subTest(text=text), self.assertRaisesRegex(ValueError, error):
                source = source_verses("<poem>{{tiết|1|1}}Dòng đầu\nDòng hai</poem>")
                build_chapters("PSA", source, {"1:1": text})


if __name__ == "__main__":
    unittest.main()
