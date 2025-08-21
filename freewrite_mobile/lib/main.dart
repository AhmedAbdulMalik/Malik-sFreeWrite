import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final baseTextTheme = ThemeData(brightness: Brightness.light).textTheme;
    final editorFont = GoogleFonts.ibmPlexMono();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Freewrite',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.black87),
        scaffoldBackgroundColor: const Color(0xFFFAFAF8),
        textTheme: baseTextTheme.copyWith(
          bodyLarge: editorFont,
          bodyMedium: editorFont,
          bodySmall: editorFont,
        ),
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F0F10),
        textTheme: GoogleFonts.ibmPlexMonoTextTheme(
          ThemeData(brightness: Brightness.dark).textTheme,
        ),
      ),
      home: const EditorScreen(),
    );
  }
}

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key});

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  final TextEditingController _textController = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  Timer? _autosaveDebounceTimer;
  String? _draftFilePath;
  bool _overlayVisible = true;
  Timer? _overlayHideTimer;

  static const Duration _autosaveDebounce = Duration(milliseconds: 800);
  static const Duration _overlayVisibleDuration = Duration(seconds: 3);

  @override
  void initState() {
    super.initState();
    _initializeDraft();
    _focusEditorOnNextFrame();
    WakelockPlus.enable();
    _textController.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _autosaveDebounceTimer?.cancel();
    _overlayHideTimer?.cancel();
    _textController.removeListener(_onTextChanged);
    _textController.dispose();
    _focusNode.dispose();
    WakelockPlus.disable();
    super.dispose();
  }

  void _focusEditorOnNextFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        FocusScope.of(context).requestFocus(_focusNode);
      }
    });
  }

  Future<void> _initializeDraft() async {
    final Directory appDocsDir = await getApplicationDocumentsDirectory();
    final String filePath = '${appDocsDir.path}/freewrite_draft.txt';
    _draftFilePath = filePath;
    final File draftFile = File(filePath);
    if (await draftFile.exists()) {
      final String existingText = await draftFile.readAsString();
      if (mounted) {
        _textController.text = existingText;
        _textController.selection = TextSelection.collapsed(offset: existingText.length);
        setState(() {});
      }
    }
  }

  void _onTextChanged() {
    _showOverlayTemporarily();
    _autosaveDebounceTimer?.cancel();
    _autosaveDebounceTimer = Timer(_autosaveDebounce, _saveDraftSafely);
    setState(() {}); // update word count
  }

  Future<void> _saveDraftSafely() async {
    try {
      final String filePath = _draftFilePath ?? await _ensureDraftPath();
      final File draftFile = File(filePath);
      await draftFile.writeAsString(_textController.text, flush: true);
    } catch (_) {
      // Intentionally ignore; keeping UI distraction-free.
    }
  }

  Future<String> _ensureDraftPath() async {
    if (_draftFilePath != null) return _draftFilePath!;
    final Directory appDocsDir = await getApplicationDocumentsDirectory();
    _draftFilePath = '${appDocsDir.path}/freewrite_draft.txt';
    return _draftFilePath!;
  }

  int get _wordCount {
    final String text = _textController.text.trim();
    if (text.isEmpty) return 0;
    final Iterable<String> words = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    return words.length;
  }

  void _showOverlayTemporarily() {
    setState(() {
      _overlayVisible = true;
    });
    _overlayHideTimer?.cancel();
    _overlayHideTimer = Timer(_overlayVisibleDuration, () {
      if (mounted) {
        setState(() {
          _overlayVisible = false;
        });
      }
    });
  }

  Future<void> _shareCurrentText() async {
    final String currentText = _textController.text;
    if (currentText.trim().isEmpty) {
      await Share.share('');
      return;
    }

    try {
      // Share as text and also attach a .txt file for convenience
      final Directory tempDir = await getTemporaryDirectory();
      final String tempPath = '${tempDir.path}/freewrite_${DateTime.now().millisecondsSinceEpoch}.txt';
      final File tempFile = File(tempPath);
      await tempFile.writeAsString(currentText, flush: true);

      await Share.shareXFiles(
        [XFile(tempFile.path)],
        text: 'Shared from Freewrite',
        subject: 'Freewrite note',
      );
    } catch (_) {
      // Fallback to text-only share
      await Share.share(currentText, subject: 'Freewrite note');
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: _showOverlayTemporarily,
      onPanDown: (_) => _showOverlayTemporarily(),
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: SafeArea(
          child: Stack(
            children: [
              _buildEditor(context),
              _buildOverlay(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEditor(BuildContext context) {
    final TextStyle editorStyle = Theme.of(context).textTheme.bodyLarge!.copyWith(
          fontSize: 18,
          height: 1.6,
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
      child: TextField(
        controller: _textController,
        focusNode: _focusNode,
        autofocus: true,
        maxLines: null,
        expands: true,
        keyboardType: TextInputType.multiline,
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.newline,
        decoration: const InputDecoration(
          border: InputBorder.none,
          hintText: 'Just write... ',
        ),
        style: editorStyle,
      ),
    );
  }

  Widget _buildOverlay(BuildContext context) {
    final Color surface = Theme.of(context).colorScheme.surface.withValues(alpha: 0.9);
    return AnimatedOpacity(
      opacity: _overlayVisible ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 300),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(16.0),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _OverlayChip(icon: Icons.edit, label: '$_wordCount words'),
                const SizedBox(width: 8),
                _IconButton(
                  icon: Icons.ios_share,
                  tooltip: 'Share',
                  onPressed: _shareCurrentText,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OverlayChip extends StatelessWidget {
  const _OverlayChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: scheme.primary.withValues(alpha: 0.9)),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium!.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

class _IconButton extends StatelessWidget {
  const _IconButton({required this.icon, required this.tooltip, required this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 18),
        ),
      ),
    );
  }
}
