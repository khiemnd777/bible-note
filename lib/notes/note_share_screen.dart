import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:share_plus/share_plus.dart';

import '../annotations/notes.dart';
import '../l10n/strings.dart';
import 'rich_note.dart';

class NoteShareScreen extends StatefulWidget {
  const NoteShareScreen({
    super.key,
    required this.note,
    required this.reference,
  });

  final BibleNote note;
  final String reference;

  @override
  State<NoteShareScreen> createState() => _NoteShareScreenState();
}

class _NoteShareScreenState extends State<NoteShareScreen> {
  static const _pixelRatio = 2.0;
  static const _maxImageHeight = 6144;
  final _artworkKey = GlobalKey();
  bool _sharing = false;

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _share(BuildContext buttonContext) async {
    if (_sharing) return;
    final artwork =
        _artworkKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final s = Strings.of(context)!;
    if (artwork.size.height * _pixelRatio > _maxImageHeight) {
      _showMessage(s.noteImageTooLong);
      return;
    }

    setState(() => _sharing = true);
    try {
      final image = await artwork.toImage(pixelRatio: _pixelRatio);
      final ByteData? encoded;
      try {
        encoded = await image.toByteData(format: ui.ImageByteFormat.png);
      } finally {
        image.dispose();
      }
      if (!mounted ||
          !buttonContext.mounted ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      if (encoded == null) throw StateError('PNG encoding failed');

      final button = buttonContext.findRenderObject() as RenderBox;
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              encoded.buffer.asUint8List(
                encoded.offsetInBytes,
                encoded.lengthInBytes,
              ),
              mimeType: 'image/png',
            ),
          ],
          fileNameOverrides: const ['bible-note.png'],
          sharePositionOrigin: button.localToGlobal(Offset.zero) & button.size,
        ),
      );
    } catch (_) {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        _showMessage(s.noteImageShareError);
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(s.noteImagePreview)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: RepaintBoundary(
                      key: _artworkKey,
                      child: SizedBox(
                        width: 540,
                        child: MediaQuery.withNoTextScaling(
                          child: _NoteArtwork(
                            note: widget.note,
                            reference: widget.reference,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Builder(
                builder: (buttonContext) => FilledButton.icon(
                  onPressed: _sharing ? null : () => _share(buttonContext),
                  icon: _sharing
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.ios_share_rounded),
                  label: Text(s.shareNoteImage),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoteArtwork extends StatelessWidget {
  const _NoteArtwork({required this.note, required this.reference});

  static const _olive = Color(0xff495b40);
  static const _ink = Color(0xff28352d);
  // Credit travels with the image because recipients may only receive the PNG.
  static const _ovcbCredit =
      'Biblica® Thiên Ban Kinh Thánh Hiện Đại™\n'
      'Biblica® Open Vietnamese Contemporary Bible™\n'
      'Copyright © 1982, 1987, 1994, 2005, 2015 by Biblica, Inc.\n'
      '“Biblica” is a trademark registered in the United States Patent and '
      'Trademark Office by Biblica, Inc. Used with permission.\n'
      'www.biblica.com · open.bible · creativecommons.org/licenses/by-sa/4.0/';

  final BibleNote note;
  final String reference;

  @override
  Widget build(BuildContext context) {
    final s = Strings.of(context)!;
    final verse = note.anchor.text;
    return ColoredBox(
      color: const Color(0xfffbf9f2),
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.appTitle,
              style: const TextStyle(
                color: _olive,
                fontWeight: FontWeight.w600,
                fontSize: 17,
              ),
            ),
            const SizedBox(height: 20),
            DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xffebefe3),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      reference,
                      style: const TextStyle(
                        color: _olive,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      verse.isEmpty ? s.noteImageEmptyVerse : verse,
                      style: TextStyle(
                        color: _ink,
                        height: 1.35,
                        fontSize: 27,
                        fontFamily:
                            Theme.of(context).platform == TargetPlatform.iOS
                            ? 'Georgia'
                            : 'serif',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              s.noteImageHeading,
              style: const TextStyle(
                color: _olive,
                fontSize: 19,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text.rich(
              RichNoteController.preview(note.body),
              style: const TextStyle(color: _ink, height: 1.4, fontSize: 25),
            ),
            if (note.anchor.edition == 'ovcb') ...[
              const SizedBox(height: 20),
              const Divider(height: 1, color: Color(0xffd4d9ca)),
              const SizedBox(height: 12),
              const Text(
                _ovcbCredit,
                style: TextStyle(color: _olive, fontSize: 14, height: 1.32),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
