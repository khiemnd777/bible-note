import 'package:bible_note/notes/rich_note.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<RichNoteController> _open(WidgetTester tester, {String? body}) async {
  final controller = RichNoteController(body: body);
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: RichNoteEditor(controller: controller, englishUi: false),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return controller;
}

Future<void> _toggle(WidgetTester tester, String format) async {
  await tester.pump();
  await tester.tap(find.byKey(ValueKey('note-$format')));
  await tester.pumpAndSettle();
}

List<TextSpan> _spans(WidgetTester tester) {
  final editable = tester.state<EditableTextState>(find.byType(EditableText));
  final span = editable.renderEditable.text! as TextSpan;
  return span.children!.cast<TextSpan>();
}

void main() {
  testWidgets(
    'Chọn chữ ở dòng đầu rồi chạm đậm trên thanh định dạng',
    (tester) async {
      await _open(tester);
      await tester.enterText(find.byType(TextField), 'Tôi yêu thương');
      await tester.pumpAndSettle();
      final editable = tester.state<EditableTextState>(
        find.byType(EditableText),
      );
      final render = editable.renderEditable;
      final box = render
          .getBoxesForSelection(
            const TextSelection(baseOffset: 1, extentOffset: 2),
          )
          .first;
      final point = render.localToGlobal(box.toRect().center);
      if (Theme.of(editable.context).platform == TargetPlatform.iOS) {
        await tester.tapAt(point);
        await tester.pump(const Duration(milliseconds: 60));
        await tester.tapAt(point);
      } else {
        await tester.longPressAt(point);
      }
      await tester.pumpAndSettle();
      expect(
        editable.textEditingValue.selection.textInside(
          editable.textEditingValue.text,
        ),
        'Tôi',
      );
      await _toggle(tester, 'bold');
      expect(_spans(tester).first.text, 'Tôi');
      expect(_spans(tester).first.style?.fontWeight, FontWeight.bold);
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('Định dạng một phần, thay thế vùng chọn và mở lại', (
    tester,
  ) async {
    final controller = await _open(tester);
    await tester.enterText(find.byType(TextField), 'Tôi yêu thương');
    controller.selection = const TextSelection(baseOffset: 7, extentOffset: 4);
    await _toggle(tester, 'bold');
    await _toggle(tester, 'italic');
    expect(_spans(tester).map((s) => s.text), ['Tôi ', 'yêu', ' thương']);
    expect(_spans(tester)[1].style?.fontWeight, FontWeight.bold);
    expect(_spans(tester)[1].style?.fontStyle, FontStyle.italic);
    expect(_spans(tester).first.style?.fontWeight, isNull);
    controller.value = const TextEditingValue(
      text: 'Tôi mến thương',
      selection: TextSelection.collapsed(offset: 7),
    );
    controller.selection = const TextSelection(baseOffset: 4, extentOffset: 14);
    await _toggle(tester, 'underline');
    final saved = controller.encode();
    final preview = RichNoteController.preview(saved);
    expect(preview.toPlainText(), 'Tôi mến thương');
    expect(preview.children![1].style?.fontWeight, FontWeight.bold);
    expect(preview.children![1].style?.fontStyle, FontStyle.italic);
    expect(preview.children!.last.style?.decoration, TextDecoration.underline);
    final reopened = await _open(tester, body: saved);
    expect(reopened.encode(), saved);
    expect(_spans(tester)[1].text, 'mến');
    expect(_spans(tester)[1].style?.fontWeight, FontWeight.bold);
    expect(_spans(tester)[1].style?.decoration, TextDecoration.underline);
    expect(_spans(tester).last.style?.fontWeight, isNull);
    expect(_spans(tester).last.style?.decoration, TextDecoration.underline);
    reopened.selection = const TextSelection(baseOffset: 4, extentOffset: 8);
    reopened.value = const TextEditingValue(
      text: 'Tôi thương',
      selection: TextSelection.collapsed(offset: 4),
    );
    await tester.pump();
    expect(_spans(tester).last.text, 'thương');
    expect(_spans(tester).last.style?.decoration, TextDecoration.underline);
    expect(_spans(tester).last.style?.fontWeight, isNull);
  });

  testWidgets('Bật và tắt đậm trước khi gõ, phân biệt chữ lặp', (tester) async {
    final controller = await _open(tester);
    await tester.enterText(find.byType(TextField), 'aa');
    controller.selection = const TextSelection.collapsed(offset: 1);
    await _toggle(tester, 'bold');
    controller.value = const TextEditingValue(
      text: 'aaa',
      selection: TextSelection.collapsed(offset: 2),
    );
    await tester.pump();
    expect(_spans(tester).map((s) => s.text), ['a', 'a', 'a']);
    expect(_spans(tester)[1].style?.fontWeight, FontWeight.bold);
    await _toggle(tester, 'bold');
    controller.value = const TextEditingValue(
      text: 'aa\nLời 🙏a',
      selection: TextSelection.collapsed(offset: 9),
    );
    await tester.pump();
    expect(_spans(tester).last.text, '\nLời 🙏a');
    expect(_spans(tester).last.style?.fontWeight, isNull);
  });

  testWidgets('Dấu tổ hợp và vùng đang gõ không lưu gạch chân tạm', (
    tester,
  ) async {
    final controller = await _open(tester);
    await _toggle(tester, 'italic');
    for (final word in ['a', 'a\u0306', 'a\u0306\u0301', 'ắ']) {
      controller.value = TextEditingValue(
        text: word,
        selection: TextSelection.collapsed(offset: word.length),
        composing: TextRange(start: 0, end: word.length),
      );
      await tester.pump();
      expect(_spans(tester).single.text, word);
      expect(_spans(tester).single.style?.fontStyle, FontStyle.italic);
      expect(_spans(tester).single.style?.decoration, TextDecoration.underline);
    }
    final saved = controller.encode();
    controller.clearComposing();
    await tester.pump();
    expect(controller.encode(), saved);
    expect(_spans(tester).single.style?.decoration, isNull);
    controller.text = 'a\u0306\u0301n';
    controller.selection = const TextSelection(baseOffset: 1, extentOffset: 2);
    await _toggle(tester, 'bold');
    expect(_spans(tester).first.text, 'a\u0306\u0301');
    expect(_spans(tester).first.style?.fontWeight, FontWeight.bold);
  });
}
