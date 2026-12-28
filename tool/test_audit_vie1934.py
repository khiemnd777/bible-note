"""Regression tests with small local fixtures for the G3 editorial list."""

import unittest

import audit_vie1934 as audit


def compare(left, right):
    return audit.assess("GEN", ["3:1"], {"3:1": left}, right, 15, "body", "3:1")


class TextComparisonTest(unittest.TestCase):
    def test_ignore_layout_but_not_accents(self):
        self.assertIsNone(compare("Đức Chúa Trời.", "Đức Chúa-Trời!"))
        self.assertIsNone(compare("Câu một", "CÂU một"))
        self.assertEqual(compare("Ngươi", "Người")["tags"], ["other"])
        self.assertEqual(compare("đàn", "đờn")["priority"], 4)

    def test_phrases_have_direction_and_original_positions(self):
        added = compare("Ban đầu. vãi", "Ban đầu.")
        self.assertIn("extra", added["tags"])
        self.assertEqual(added["diff"][0][:2], ([9, 12], [8, 8]))
        missing = compare("Các ngươi đi", "Các ngươi chớ đi")
        self.assertIn("missing", missing["tags"])
        self.assertEqual(missing["priority"], 1)
        self.assertEqual(missing["diff"][0][:2], ([10, 10], [10, 13]))

    def test_legacy_accents_repeats_and_legitimate_uppercase(self):
        for left, right in (("Aáy", "Ấy"), ("k”", "kỳ"), ("ỗch", "Ích"),
                            ("ðýõòc", "được"), ("hu”nh", "huỳnh")):
            with self.subTest(left=left):
                self.assertIn("encoding", compare(left, right)["tags"])
        self.assertIsNone(compare("Uống Yên", "Uống Yên"))
        self.assertIn("repeat", compare("thánhhh", "thánh")["tags"])

    def test_embedded_numbering_and_bridges_are_not_extra_words(self):
        r = compare("(039-2) Câu một. 1: 15 Câu hai", "Câu một. Câu hai")
        self.assertEqual(r["tags"], ["number"])
        self.assertFalse(r["diff"])
        r = audit.assess("GEN", ["1:1", "1:2"], {"1:1": "A", "1:2": "B"},
                         "A B", 13, "body", "1:1")
        self.assertEqual(r["tags"], ["group"])
        self.assertEqual(len(r["refs"]), 2)

    def test_footnotes_do_not_borrow_neighbouring_verses(self):
        acts = "<ref>Có bản cũ thêm rằng: Vế cuối. 7 Câu giữa. 8 Vế đầu.</ref>"
        self.assertEqual(audit.footnote(acts, "24:7"), "Câu giữa.")
        mark = '<ref name="b">Có mấy bản thêm hai câu 44 và 46 rằng: Câu lặp.</ref>'
        for ref in ("9:44", "9:46"):
            self.assertEqual(audit.footnote(mark, ref), "Câu lặp.")
        with self.assertRaises(ValueError):
            audit.footnote("<ref>khác</ref>", "9:44")

    def test_report_escapes_embedded_markup(self):
        payload = audit.render({"a": "</script><script>alert(1)</script>"})
        self.assertNotIn(b"<script>alert(1)", payload)
        self.assertNotIn(b"<!--AUDIT_DATA-->", payload)


if __name__ == "__main__":
    unittest.main()
