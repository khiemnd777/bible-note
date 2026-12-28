import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'l10n/strings.dart';
import 'reader/reader_model.dart';
import 'reader/reader_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BibleNoteApp());
}

class BibleNoteApp extends StatefulWidget {
  const BibleNoteApp({super.key});
  @override
  State<BibleNoteApp> createState() => _BibleNoteAppState();
}

class _BibleNoteAppState extends State<BibleNoteApp> {
  ReaderModel? _model;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _open();
  }

  Future<void> _open() async {
    setState(() => _error = false);
    try {
      final model = await ReaderModel.open();
      if (!mounted) {
        model.dispose();
        return;
      }
      setState(() => _model = model);
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'bible_note',
        ),
      );
      if (mounted) setState(() => _error = true);
    }
  }

  @override
  void dispose() {
    _model?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final model = _model;
    final theme = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xff4f6448),
        surface: const Color(0xfffbf9f2),
      ),
      scaffoldBackgroundColor: const Color(0xfffbf9f2),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xfffbf9f2),
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      dividerColor: const Color(0xffdeded2),
    );
    return ListenableBuilder(
      listenable: model ?? const AlwaysStoppedAnimation(0),
      builder: (context, _) => MaterialApp(
        debugShowCheckedModeBanner: false,
        onGenerateTitle: (ctx) => Strings.of(ctx)!.appTitle,
        locale: Locale(model?.locale ?? 'vi'),
        localizationsDelegates: Strings.localizationsDelegates,
        supportedLocales: Strings.supportedLocales,
        theme: theme,
        home: model != null
            ? ReaderScreen(model: model)
            : Builder(
                builder: (ctx) {
                  final s = Strings.of(ctx)!;
                  return Scaffold(
                    body: Center(
                      child: _error
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(s.loadError),
                                TextButton(
                                  onPressed: _open,
                                  child: Text(s.retry),
                                ),
                              ],
                            )
                          : const CircularProgressIndicator(),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
