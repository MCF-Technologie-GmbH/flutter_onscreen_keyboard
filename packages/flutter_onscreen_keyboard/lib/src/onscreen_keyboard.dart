import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui show BoxHeightStyle, BoxWidthStyle;

import 'package:clock/clock.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_onscreen_keyboard/flutter_onscreen_keyboard.dart';
import 'package:flutter_onscreen_keyboard/src/constants/action_key_type.dart';
import 'package:flutter_onscreen_keyboard/src/theme/onscreen_keyboard_theme.dart';
import 'package:flutter_onscreen_keyboard/src/types.dart';
import 'package:flutter_onscreen_keyboard/src/utils/extensions.dart';
import 'package:flutter_onscreen_keyboard/src/widgets/focused_field_tap_region.dart';

part 'onscreen_keyboard_controller.dart';
part 'onscreen_keyboard_field_state.dart';
part 'onscreen_keyboard_text_field.dart';
part 'onscreen_keyboard_text_form_field.dart';

/// A customizable on-screen keyboard widget.
///
/// Wrap your application with this widget to enable the
/// on-screen keyboard functionality.
class OnscreenKeyboard extends StatefulWidget {
  /// Creates an [OnscreenKeyboard].
  const OnscreenKeyboard({
    required this.child,
    super.key,
    this.layout,
    this.theme,
    this.width,
    this.dragHandle,
    this.aspectRatio,
    this.showControlBar = true,
    this.buildControlBarActions,
    this.presentation = OnscreenKeyboardPresentation.floating,
    this.typingMode = OnscreenKeyboardTypingMode.off,
    this.locale,
    this.languageModel,
    this.layoutResolver,
    this.feedback = const OnscreenKeyboardFeedback(),
    this.editingGestures = const OnscreenKeyboardEditingGestures(),
    this.suggestionBarBuilder,
    this.suggestionBarHeight = 44,
    this.swipeTypingEnabled = true,
    this.onSwipeDiagnostic,
    this.minimumSwipeConfidence = .48,
    this.minimumSwipeScoreMargin = .12,
    this.dockedHeight,
    this.overlayDragEnabled = false,
    this.enabled = true,
    this.openOnTouchOnly = false,
  }) : assert(
         suggestionBarHeight > 0,
         'suggestionBarHeight must be greater than zero.',
       );

  /// The main application child widget.
  final Widget child;

  /// Whether fields and controller calls may show this keyboard.
  ///
  /// Disabling an open keyboard closes and detaches it immediately. Defaults
  /// to true for compatibility with earlier releases.
  final bool enabled;

  /// Whether fields open the keyboard only for finger or pen input.
  ///
  /// When true, a field opens the keyboard on focus or press only when the
  /// last input was a touch or stylus press. A focus reached with a mouse,
  /// a trackpad or the Tab key leaves it closed, and pressing a text or
  /// editing key on a hardware keyboard closes an open keyboard (the key
  /// still reaches the focused field). A direct
  /// [OnscreenKeyboardController.open] call always opens it. Defaults to false
  /// for compatibility.
  final bool openOnTouchOnly;

  /// The layout configuration for the keyboard.
  ///
  /// If not provided, a default layout will be selected automatically
  /// based on the current [defaultTargetPlatform] — a [MobileKeyboardLayout]
  /// for Android/iOS/Fuchsia and a [DesktopKeyboardLayout] for
  /// macOS/Windows/Linux.
  final KeyboardLayout? layout;

  /// Custom theme for the on-screen keyboard UI.
  ///
  /// If not provided, a default theme based on
  /// the current [ThemeData] will be used.
  final OnscreenKeyboardThemeData? theme;

  /// An optional width configuration function for the keyboard.
  final WidthGetter? width;

  /// A widget displayed as a drag handle to move the keyboard.
  ///
  /// Floating presentation always supports dragging. Overlay presentation
  /// uses this widget when [overlayDragEnabled] is true.
  final Widget? dragHandle;

  /// {@macro keyboardLayout.aspectRatio}
  final double? aspectRatio;

  /// Whether to show the control bar at the top of the keyboard.
  /// Defaults to `true`.
  final bool showControlBar;

  /// {@macro controlBar.actions}
  final ActionsBuilder? buildControlBarActions;

  /// Whether the keyboard floats above or docks below the application.
  final OnscreenKeyboardPresentation presentation;

  /// Offline language-assistance behavior.
  final OnscreenKeyboardTypingMode typingMode;

  /// Locale override. When omitted the app locale is followed.
  final Locale? locale;

  /// Optional offline language model.
  final OnscreenKeyboardSuggestionModel? languageModel;

  /// Optional field- and locale-aware layout resolver.
  final OnscreenKeyboardLayoutResolver? layoutResolver;

  /// Key interaction feedback.
  final OnscreenKeyboardFeedback feedback;

  /// Familiar cursor, punctuation, and word-deletion gestures.
  final OnscreenKeyboardEditingGestures editingGestures;

  /// Optional replacement for the default three-slot suggestion bar.
  final SuggestionBarBuilder? suggestionBarBuilder;

  /// Height reserved for the phone presentation's suggestion/utility bar.
  ///
  /// Defaults to 44 logical pixels for compatibility.
  final double suggestionBarHeight;

  /// Whether experimental swipe decoding is enabled.
  ///
  /// Defaults to `true` for compatibility. Products that do not explicitly
  /// validate swipe quality should set this to `false`.
  final bool swipeTypingEnabled;

  /// Optional, explicit local diagnostics callback for swipe tuning.
  final ValueChanged<OnscreenKeyboardSwipeDiagnostic>? onSwipeDiagnostic;

  /// Minimum decoder confidence required for automatic swipe insertion.
  final double minimumSwipeConfidence;

  /// Minimum score separation from the runner-up for automatic insertion.
  final double minimumSwipeScoreMargin;

  /// Optional docked or overlay phone-keyboard height.
  ///
  /// Defaults to a responsive viewport fraction.
  final HeightGetter? dockedHeight;

  /// Whether overlay presentation exposes a handle for vertical movement.
  ///
  /// The keyboard follows the pointer directly and remains at its released
  /// height. Defaults to false for compatibility.
  final bool overlayDragEnabled;

  /// A builder to wrap the app with [OnscreenKeyboard].
  ///
  /// This provides a convenient way to globally integrate the
  /// on-screen keyboard into your app by setting it as the
  /// `builder` of your [MaterialApp] or [WidgetsApp].
  ///
  /// ### Example
  /// ```dart
  /// MaterialApp(
  ///   builder: OnscreenKeyboard.builder(
  ///     width: (context) => 600,
  ///     aspectRatio: 5 / 2,
  ///     // ...more options
  ///   ),
  ///   home: const HomeScreen(),
  /// );
  /// ```
  ///
  /// - [theme]: Custom theme configuration for the keyboard, such as color,
  ///   shadow, border, margin, and shape. If null, defaults will be applied.
  /// - [layout]: Keyboard layout to render. Falls back to default layout
  ///   if not set.
  /// - [width]: A function that returns the keyboard's width.
  /// - [showControlBar]: Whether to show the control bar at the top of the
  ///   keyboard. Defaults to `true`.
  /// - [dragHandle]: A widget to show as the drag handle above the keyboard.
  ///   If null, a default handle is shown.
  /// - [overlayDragEnabled]: Whether overlay presentation may be repositioned
  ///   vertically with its drag handle.
  /// - [openOnTouchOnly]: Whether fields open the keyboard only for finger or
  ///   pen input, and a hardware key closes it.
  /// - [suggestionBarHeight]: Height of the phone suggestion/utility bar.
  /// - [aspectRatio]: Determines the width-to-height ratio of the
  ///   keyboard widget.
  /// - [buildControlBarActions]: A callback that builds trailing action widgets
  ///   (e.g., move, close) in the keyboard's control bar. If omitted, default
  ///   actions are shown.
  ///
  /// Returns a [TransitionBuilder] to be passed to [MaterialApp.builder].
  ///
  /// See also:
  ///  - [OnscreenKeyboard.new], which creates an [OnscreenKeyboard] widget.
  static TransitionBuilder builder({
    OnscreenKeyboardThemeData? theme,
    KeyboardLayout? layout,
    WidthGetter? width,
    bool showControlBar = true,
    Widget? dragHandle,
    double? aspectRatio,
    ActionsBuilder? buildControlBarActions,
    OnscreenKeyboardPresentation presentation =
        OnscreenKeyboardPresentation.floating,
    OnscreenKeyboardTypingMode typingMode = OnscreenKeyboardTypingMode.off,
    Locale? locale,
    OnscreenKeyboardSuggestionModel? languageModel,
    OnscreenKeyboardLayoutResolver? layoutResolver,
    OnscreenKeyboardFeedback feedback = const OnscreenKeyboardFeedback(),
    OnscreenKeyboardEditingGestures editingGestures =
        const OnscreenKeyboardEditingGestures(),
    SuggestionBarBuilder? suggestionBarBuilder,
    double suggestionBarHeight = 44,
    bool swipeTypingEnabled = true,
    ValueChanged<OnscreenKeyboardSwipeDiagnostic>? onSwipeDiagnostic,
    double minimumSwipeConfidence = .48,
    double minimumSwipeScoreMargin = .12,
    HeightGetter? dockedHeight,
    bool overlayDragEnabled = false,
    bool enabled = true,
    bool openOnTouchOnly = false,
  }) => (context, child) {
    return OnscreenKeyboard(
      theme: theme,
      layout: layout,
      width: width,
      showControlBar: showControlBar,
      dragHandle: dragHandle,
      aspectRatio: aspectRatio,
      buildControlBarActions: buildControlBarActions,
      presentation: presentation,
      typingMode: typingMode,
      locale: locale,
      languageModel: languageModel,
      layoutResolver: layoutResolver,
      feedback: feedback,
      editingGestures: editingGestures,
      suggestionBarBuilder: suggestionBarBuilder,
      suggestionBarHeight: suggestionBarHeight,
      swipeTypingEnabled: swipeTypingEnabled,
      onSwipeDiagnostic: onSwipeDiagnostic,
      minimumSwipeConfidence: minimumSwipeConfidence,
      minimumSwipeScoreMargin: minimumSwipeScoreMargin,
      dockedHeight: dockedHeight,
      overlayDragEnabled: overlayDragEnabled,
      enabled: enabled,
      openOnTouchOnly: openOnTouchOnly,
      child: child!,
    );
  };

  /// Gets the nearest [OnscreenKeyboardController] from the widget tree.
  static OnscreenKeyboardController of(BuildContext context) {
    final provider = context
        .getInheritedWidgetOfExactType<_OnscreenKeyboardProvider>();
    assert(provider != null, '''
No OnscreenKeyboard found in context. Did you wrap your app with OnscreenKeyboard?

    MaterialApp(
      builder: OnscreenKeyboard.builder(),  // <- add this line
      home: const App(),
    )
    ''');
    return provider!.state;
  }

  @override
  State<OnscreenKeyboard> createState() => _OnscreenKeyboardState();
}

class _OnscreenKeyboardState extends State<OnscreenKeyboard>
    implements OnscreenKeyboardController {
  /// Whether to show the secondary keys.
  bool get _showSecondary => _capsLock || _shift || _shiftHeld;

  final _pressedActionKeys = <String>{};
  bool _shift = false;
  bool _capsLock = false;
  DateTime? _lastShiftTap;

  /// Shift is physically held down; letters typed meanwhile stay uppercase
  /// and the release is not counted as a tap.
  bool _shiftHeld = false;
  bool _typedWhileShiftHeld = false;

  /// The current one-shot shift was armed automatically at a field or
  /// sentence start. Only an automatically armed shift is disarmed again
  /// automatically; a manual tap always wins.
  bool _autoShift = false;

  /// Whether the first letter of the word currently being typed was
  /// capitalized by [_maybeAutoShift]. This lets autocorrect preserve the
  /// keyboard's own sentence casing without treating manually capitalized
  /// words as safe automatic replacements.
  bool _currentWordWasAutoShifted = false;

  /// Two shift taps within this window toggle caps lock.
  static const Duration shiftDoubleTapWindow = Duration(seconds: 1);
  Locale _locale = const Locale('en');
  late OnscreenKeyboardTypingMode _typingMode = widget.typingMode;
  List<OnscreenKeyboardSuggestion> _suggestions = const [];
  String? _suggestionPrefix;
  OnscreenKeyboardCancellationToken? _requestToken;
  TextEditingValue? _correctionBefore;
  TextEditingValue? _correctionAfter;
  String? _correctionOriginal;
  String? _correctionReplacement;
  List<String> _correctionPreviousWords = const [];
  final List<OnscreenKeyboardTapSample> _tapSamples = [];
  Map<String, Offset> _keyCenters = const {};
  DateTime? _lastSpaceTap;
  TextEditingValue? _swipeBefore;
  TextEditingValue? _swipeAfter;
  OnscreenKeyboardSwipeData? _lastSwipeGesture;
  List<OnscreenKeyboardSuggestion> _lastSwipeSuggestions = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.locale == null) {
      final next = Localizations.maybeLocaleOf(context) ?? const Locale('en');
      if (_locale != next) _locale = next;
    } else {
      _locale = widget.locale!;
    }
    _ensureValidMode();
  }

  @override
  void didUpdateWidget(covariant OnscreenKeyboard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled && !widget.enabled) {
      close();
    }
    if (widget.locale != oldWidget.locale && widget.locale != null) {
      _locale = widget.locale!;
    }
    if (widget.typingMode != oldWidget.typingMode) {
      _typingMode = widget.typingMode;
    }
    if (oldWidget.overlayDragEnabled && !widget.overlayDragEnabled) {
      _overlayVerticalPosition = 1;
      _fieldClearancePosition = null;
    }
    if (widget.languageModel != oldWidget.languageModel ||
        widget.typingMode != oldWidget.typingMode ||
        widget.locale != oldWidget.locale ||
        widget.layout != oldWidget.layout ||
        widget.layoutResolver != oldWidget.layoutResolver ||
        widget.swipeTypingEnabled != oldWidget.swipeTypingEnabled) {
      _requestToken?.cancel();
      _suggestions = const [];
      _suggestionPrefix = null;
      _tapSamples.clear();
      _keyCenters = const {};
      if (!widget.swipeTypingEnabled) _clearSwipeUndo();
      _ensureValidMode();
      unawaited(_refreshSuggestions());
    }
  }

  @override
  KeyboardLayout get layout => _resolveLayout();

  void _onKeyDown(OnscreenKeyboardKey key) {
    switch (key) {
      case TextKey():
        _handleTexTextKeyDown(key);
      case ActionKey():
        _handleActionKeyDown(key);
    }

    for (final listener in _rawKeyDownListeners) {
      listener(key);
    }
  }

  void _onKeyUp(OnscreenKeyboardKey key) {
    switch (key) {
      case TextKey():
        break;
      case ActionKey():
        _handleActionKeyUp(key);
    }
  }

  void _handleTexTextKeyDown(TextKey key) {
    _acceptPendingCorrection();
    final text = key.getText(secondary: _showSecondary);
    final isBoundary = _isWordBoundary(text);
    final field = activeTextField;
    if (!isBoundary &&
        _autoShift &&
        field != null &&
        _currentWordRange(field.controller.value).isCollapsed &&
        RegExp(r'[\p{L}\p{M}]', unicode: true).hasMatch(text)) {
      _currentWordWasAutoShifted = true;
    }
    final boundaryWasAutoShifted = isBoundary && _currentWordWasAutoShifted;
    final boundaryRange = isBoundary && field != null
        ? _currentWordRange(field.controller.value)
        : TextRange.empty;
    final boundaryOriginal = field == null || boundaryRange.isCollapsed
        ? ''
        : field.controller.text.substring(
            boundaryRange.start,
            boundaryRange.end,
          );
    final cachedSuggestionsMatch =
        boundaryOriginal.isNotEmpty &&
        _suggestionPrefix?.toLowerCase() == boundaryOriginal.toLowerCase();
    final corrected =
        isBoundary &&
        _maybeApplyCachedCorrection(
          automaticallyCapitalized: boundaryWasAutoShifted,
        );
    final resolveCorrectionAfterBoundary =
        isBoundary &&
        !corrected &&
        !cachedSuggestionsMatch &&
        boundaryOriginal.isNotEmpty &&
        _canRequestBoundaryCorrection(field);
    final beforeBoundary = resolveCorrectionAfterBoundary
        ? field!.controller.value
        : null;
    final previousWords = resolveCorrectionAfterBoundary
        ? _wordsBeforeCursor(includeCurrent: false)
        : const <String>[];
    final boundaryTapSamples = resolveCorrectionAfterBoundary
        ? List<OnscreenKeyboardTapSample>.unmodifiable(_tapSamples)
        : const <OnscreenKeyboardTapSample>[];
    final boundaryKeyCenters = resolveCorrectionAfterBoundary
        ? Map<String, Offset>.unmodifiable(_keyCenters)
        : const <String, Offset>{};
    if (isBoundary) {
      _tapSamples.clear();
      _keyCenters = const {};
      _currentWordWasAutoShifted = false;
    }
    final handled =
        (text == ' ' && _maybeInsertDoubleSpacePeriod()) ||
        (_isPunctuation(text) && _replaceSpaceWithPunctuation(text));
    if (!handled) _insertText(text);
    if (corrected) _correctionAfter = activeTextField?.controller.value;
    if (text != ' ') _lastSpaceTap = null;
    _clearSwipeUndoUnlessCurrent();
    if (_shiftHeld && text.trim().isNotEmpty) {
      _typedWhileShiftHeld = true;
      if (_shift) {
        setState(() {
          _shift = false;
          _autoShift = false;
          _lastShiftTap = null;
        });
      }
    } else if (_shift && !_capsLock && text.trim().isNotEmpty) {
      setState(() {
        _shift = false;
        _autoShift = false;
        _lastShiftTap = null;
        _pressedActionKeys.remove(ActionKeyType.shift);
      });
    }
    _maybeAutoShift();
    final afterBoundary = field?.controller.value;
    if (resolveCorrectionAfterBoundary &&
        beforeBoundary != null &&
        afterBoundary != null &&
        afterBoundary != beforeBoundary) {
      unawaited(
        _resolveCorrectionAfterBoundary(
          field: field!,
          beforeBoundary: beforeBoundary,
          afterBoundary: afterBoundary,
          wordRange: boundaryRange,
          original: boundaryOriginal,
          previousWords: previousWords,
          tapSamples: boundaryTapSamples,
          keyCenters: boundaryKeyCenters,
          automaticallyCapitalized: boundaryWasAutoShifted,
        ),
      );
    } else {
      unawaited(_afterTextInput(text, learnBoundary: !corrected));
    }
  }

  /// Applies the armed shift to a word inserted as a whole (swipe
  /// candidate, accepted suggestion) the way typing its first letter would.
  String _casedWord(String word) {
    if (word.isEmpty) return word;
    if (_capsLock) return word.toUpperCase();
    if (_shift || _shiftHeld) {
      return word[0].toUpperCase() + word.substring(1);
    }
    return word;
  }

  /// A whole word consumed the one-shot shift exactly like a letter does.
  void _consumeShiftAfterWord() {
    if (_shiftHeld) {
      _typedWhileShiftHeld = true;
    }
    if (_shift && !_capsLock) {
      setState(() {
        _shift = false;
        _autoShift = false;
        _lastShiftTap = null;
        if (!_shiftHeld) _pressedActionKeys.remove(ActionKeyType.shift);
      });
    }
    _maybeAutoShift();
  }

  void _insertText(String text, {bool replaceCurrentWord = false}) {
    final field = activeTextField;
    final controller = field?.controller;
    if (field == null || controller == null || !controller.selection.isValid) {
      return;
    }
    var start = controller.selection.start;
    final end = controller.selection.end;
    if (replaceCurrentWord && controller.selection.isCollapsed) {
      start = _currentWordRange(controller.value).start;
    }
    _replaceRange(start, end, text);
  }

  bool _replaceRange(int start, int end, String text) {
    final field = activeTextField;
    final controller = field?.controller;
    if (field == null || controller == null) return false;
    final oldValue = controller.value;
    var newValue = TextEditingValue(
      text: controller.text.replaceRange(start, end, text),
      selection: TextSelection.collapsed(offset: start + text.length),
    );
    for (final formatter
        in field.inputFormatters ?? const <TextInputFormatter>[]) {
      newValue = formatter.formatEditUpdate(oldValue, newValue);
    }
    if (newValue == oldValue) return false;
    controller.value = newValue;
    if (newValue.text != oldValue.text) field.onChanged?.call(newValue.text);
    return true;
  }

  bool _isPunctuation(String text) =>
      text.length == 1 && RegExp('[.,!?;:]').hasMatch(text);

  bool _replaceSpaceWithPunctuation(String punctuation) {
    final controller = activeTextField?.controller;
    if (controller == null ||
        !controller.selection.isValid ||
        !controller.selection.isCollapsed ||
        controller.selection.start < 1 ||
        controller.text[controller.selection.start - 1] != ' ') {
      return false;
    }
    final offset = controller.selection.start;
    return _replaceRange(offset - 1, offset, punctuation);
  }

  bool _maybeInsertDoubleSpacePeriod() {
    if (!widget.editingGestures.doubleSpacePeriod) return false;
    final now = DateTime.now();
    final controller = activeTextField?.controller;
    final offset = controller?.selection.start ?? -1;
    final isDoubleTap =
        _lastSpaceTap != null &&
        now.difference(_lastSpaceTap!) <= const Duration(milliseconds: 350);
    _lastSpaceTap = now;
    if (!isDoubleTap ||
        controller == null ||
        !controller.selection.isValid ||
        !controller.selection.isCollapsed ||
        offset < 2 ||
        controller.text[offset - 1] != ' ' ||
        !RegExp(
          r'[\p{L}\p{N}\p{M}]',
          unicode: true,
        ).hasMatch(controller.text[offset - 2])) {
      return false;
    }
    _lastSpaceTap = null;
    return _replaceRange(offset - 1, offset, '. ');
  }

  bool _isWordBoundary(String text) => RegExp(r'^\s|[.,!?;:]$').hasMatch(text);

  Future<void> _afterTextInput(String text, {bool learnBoundary = true}) async {
    if (_isWordBoundary(text) && learnBoundary) {
      final words = _wordsBeforeCursor();
      if (words.isNotEmpty &&
          activeTextField!.fieldConfiguration.allowsLearning) {
        final model = widget.languageModel;
        if (model != null && model is OnscreenKeyboardContextLanguageModel) {
          await (model as OnscreenKeyboardContextLanguageModel)
              .learnAcceptedContext(
                locale: _locale,
                word: words.last,
                previousWord: words.length > 1 ? words[words.length - 2] : null,
                previousPreviousWord: words.length > 2
                    ? words[words.length - 3]
                    : null,
              );
        } else {
          await model?.learnAcceptedWord(
            locale: _locale,
            word: words.last,
            previousWord: words.length > 1 ? words[words.length - 2] : null,
          );
        }
      }
    }
    await _refreshSuggestions();
  }

  bool _maybeApplyCachedCorrection({required bool automaticallyCapitalized}) {
    final field = activeTextField;
    if (_typingMode != OnscreenKeyboardTypingMode.autocorrect ||
        field == null ||
        !field.fieldConfiguration.allowsAutocorrect ||
        _suggestions.isEmpty) {
      return false;
    }
    final range = _currentWordRange(field.controller.value);
    if (range.isCollapsed) return false;
    final original = field.controller.text.substring(range.start, range.end);
    if (_suggestionPrefix?.toLowerCase() != original.toLowerCase()) {
      return false;
    }
    final candidate = _automaticCorrectionFor(
      original,
      _suggestions,
      automaticallyCapitalized: automaticallyCapitalized,
    );
    if (candidate == null) return false;
    final replacement = _preserveAutomaticCapitalization(
      candidate.word,
      original: original,
      automaticallyCapitalized: automaticallyCapitalized,
    );
    _correctionOriginal = original;
    _correctionReplacement = replacement;
    _correctionPreviousWords = _wordsBeforeCursor(includeCurrent: false);
    _correctionBefore = field.controller.value;
    _insertText(replacement, replaceCurrentWord: true);
    _correctionAfter = field.controller.value;
    return true;
  }

  OnscreenKeyboardSuggestion? _automaticCorrectionFor(
    String original,
    List<OnscreenKeyboardSuggestion> suggestions, {
    required bool automaticallyCapitalized,
  }) {
    if (suggestions.any(
      (suggestion) =>
          suggestion.kind == OnscreenKeyboardSuggestionKind.typed &&
          suggestion.exactMatch,
    )) {
      return null;
    }
    final corrections = suggestions
        .where(
          (suggestion) =>
              suggestion.kind != OnscreenKeyboardSuggestionKind.typed,
        )
        .toList(growable: false);
    if (corrections.isEmpty) return null;
    final candidate = corrections.first;
    final margin = corrections.length < 2
        ? candidate.score
        : candidate.score - corrections[1].score;
    final requiredMargin = _locale.languageCode.toLowerCase() == 'de'
        ? 1.3
        : 1.7;
    if (candidate.word.toLowerCase() == original.toLowerCase() ||
        candidate.confidence < .985 ||
        margin < requiredMargin ||
        !_safeToCorrect(
          original,
          automaticallyCapitalized: automaticallyCapitalized,
        )) {
      return null;
    }
    return candidate;
  }

  bool _canRequestBoundaryCorrection(OnscreenKeyboardFieldState? field) =>
      _typingMode == OnscreenKeyboardTypingMode.autocorrect &&
      widget.languageModel != null &&
      field != null &&
      field.fieldConfiguration.allowsAutocorrect &&
      field.fieldConfiguration.allowsSuggestions;

  Future<void> _resolveCorrectionAfterBoundary({
    required OnscreenKeyboardFieldState field,
    required TextEditingValue beforeBoundary,
    required TextEditingValue afterBoundary,
    required TextRange wordRange,
    required String original,
    required List<String> previousWords,
    required List<OnscreenKeyboardTapSample> tapSamples,
    required Map<String, Offset> keyCenters,
    required bool automaticallyCapitalized,
  }) async {
    final model = widget.languageModel;
    if (model == null) return;
    _requestToken?.cancel();
    final token = OnscreenKeyboardCancellationToken();
    _requestToken = token;
    try {
      final result = await model.suggestions(
        OnscreenKeyboardSuggestionRequest(
          locale: _locale,
          prefix: original,
          previousWord: previousWords.isEmpty ? null : previousWords.last,
          previousPreviousWord: previousWords.length < 2
              ? null
              : previousWords[previousWords.length - 2],
          tapSamples: tapSamples,
          keyCenters: keyCenters,
          cancellationToken: token,
        ),
      );
      if (!mounted ||
          token.isCancelled ||
          token != _requestToken ||
          activeTextField != field ||
          field.controller.value != afterBoundary) {
        return;
      }
      final candidate = _automaticCorrectionFor(
        original,
        result,
        automaticallyCapitalized: automaticallyCapitalized,
      );
      if (candidate == null) {
        await _afterTextInput(' ');
        return;
      }
      final replacement = _preserveAutomaticCapitalization(
        candidate.word,
        original: original,
        automaticallyCapitalized: automaticallyCapitalized,
      );
      _correctionOriginal = original;
      _correctionReplacement = replacement;
      _correctionPreviousWords = previousWords;
      _correctionBefore = beforeBoundary;
      if (!_replaceRange(wordRange.start, wordRange.end, replacement)) {
        await _afterTextInput(' ');
        return;
      }
      final boundaryLength =
          afterBoundary.text.length - beforeBoundary.text.length;
      field.controller.selection = TextSelection.collapsed(
        offset: wordRange.start + replacement.length + boundaryLength,
      );
      _correctionAfter = field.controller.value;
      await _refreshSuggestions();
    } on OnscreenKeyboardRequestCancelled {
      // A later key press superseded this boundary correction.
    }
  }

  void _acceptPendingCorrection() {
    final original = _correctionOriginal;
    final replacement = _correctionReplacement;
    final field = activeTextField;
    if (original == null || replacement == null || field == null) return;
    if (field.controller.value == _correctionAfter &&
        field.fieldConfiguration.allowsLearning) {
      final model = widget.languageModel;
      switch (model) {
        case final OnscreenKeyboardCorrectionLearningModel correctionModel:
          unawaited(
            correctionModel.recordCorrectionOutcome(
              locale: _locale,
              original: original,
              replacement: replacement,
              accepted: true,
            ),
          );
      }
      switch (model) {
        case final OnscreenKeyboardContextLanguageModel contextModel:
          unawaited(
            contextModel.learnAcceptedContext(
              locale: _locale,
              word: replacement,
              previousWord: _correctionPreviousWords.isEmpty
                  ? null
                  : _correctionPreviousWords.last,
              previousPreviousWord: _correctionPreviousWords.length < 2
                  ? null
                  : _correctionPreviousWords[_correctionPreviousWords.length -
                        2],
            ),
          );
        default:
          unawaited(
            model?.learnAcceptedWord(
              locale: _locale,
              word: replacement,
              previousWord: _correctionPreviousWords.isEmpty
                  ? null
                  : _correctionPreviousWords.last,
            ),
          );
      }
    }
    _clearCorrectionUndo();
  }

  void _clearCorrectionUndo() {
    _correctionBefore = null;
    _correctionAfter = null;
    _correctionOriginal = null;
    _correctionReplacement = null;
    _correctionPreviousWords = const [];
  }

  bool _safeToCorrect(String word, {required bool automaticallyCapitalized}) {
    final lowercase = word.toLowerCase();
    final hasAutomaticInitialCapital =
        automaticallyCapitalized &&
        word.length > 1 &&
        word[0] == word[0].toUpperCase() &&
        word.substring(1) == word.substring(1).toLowerCase();
    return (word == lowercase || hasAutomaticInitialCapital) &&
        RegExp(r'^[\p{L}]+$', unicode: true).hasMatch(word) &&
        !word.contains(RegExp(r'[/@._\d]'));
  }

  String _preserveAutomaticCapitalization(
    String candidate, {
    required String original,
    required bool automaticallyCapitalized,
  }) {
    if (!automaticallyCapitalized ||
        candidate.isEmpty ||
        original.length < 2 ||
        original[0] != original[0].toUpperCase() ||
        original.substring(1) != original.substring(1).toLowerCase()) {
      return candidate;
    }
    return candidate[0].toUpperCase() + candidate.substring(1);
  }

  void _handleActionKeyDown(ActionKey key) {
    if (key.name == ActionKeyType.language) {
      switchLocale();
      return;
    }
    if (key.name == ActionKeyType.shift) {
      _beginShiftHold();
      return;
    }
    if (key.name == ActionKeyType.capslock) {
      _handleShift(key.name);
      return;
    }
    if (!key.canHold) {
      setState(() => _pressedActionKeys.add(key.name));
    }

    if (activeTextField?.controller case final controller?
        when controller.selection.isValid) {
      final originalText = controller.text;

      switch (key.name) {
        case ActionKeyType.backspace:
          if (undoLastCorrection()) return;
          if (_undoLastSwipe()) return;
          if (controller.text.isEmpty) return;
          String? newText;
          int? offset;
          if (!controller.selection.isCollapsed) {
            newText = controller.text.replaceRange(
              controller.start,
              controller.end,
              '',
            );
            offset = controller.start;
          } else if (controller.start > 0) {
            // handling emojis
            final leftSide = controller.text
                .substring(0, controller.start)
                .characters
                .toList();
            final rightSide = controller.text.substring(controller.start);
            offset = controller.start - leftSide.removeLast().length;
            newText = leftSide.join() + rightSide;
          }
          if (newText != null && offset != null) {
            controller.value = TextEditingValue(
              text: newText,
              selection: TextSelection.collapsed(offset: offset),
            );

            // Call onChanged callback if text changed
            if (newText != originalText && activeTextField!.onChanged != null) {
              activeTextField!.onChanged!(newText);
            }
          }
          _maybeAutoShift();

        case ActionKeyType.tab:
          if (!controller.selection.isValid) return;
          final newText = controller.text.replaceRange(
            controller.start,
            controller.end,
            '\t',
          );
          controller.value = TextEditingValue(
            text: newText,
            selection: TextSelection.collapsed(offset: controller.start + 1),
          );

          // Call onChanged callback if text changed
          if (newText != originalText && activeTextField!.onChanged != null) {
            activeTextField!.onChanged!(newText);
          }

        case ActionKeyType.enter:
          if (!controller.selection.isValid) return;
          final action = activeTextField!.fieldConfiguration.inputAction;
          if (activeTextField!.fieldConfiguration.multiline &&
              (action == null || action == TextInputAction.newline)) {
            final newText = controller.text.replaceRange(
              controller.start,
              controller.end,
              '\n',
            );
            controller.value = TextEditingValue(
              text: newText,
              selection: TextSelection.collapsed(offset: controller.start + 1),
            );

            // Call onChanged callback if text changed
            if (newText != originalText && activeTextField!.onChanged != null) {
              activeTextField!.onChanged!(newText);
            }
            _maybeAutoShift();
          } else {
            activeTextField!.onEditingComplete?.call();
            activeTextField!.onSubmitted?.call(controller.text);
            if (action == TextInputAction.next) {
              activeTextField!.focusNode.nextFocus();
            } else {
              activeTextField!.focusNode.unfocus();
            }
          }

        case ActionKeyType.capslock:
          break;
        case ActionKeyType.shift:
          break;
      }
    }
  }

  void _handleActionKeyUp(ActionKey key) {
    if (key.name == ActionKeyType.shift) {
      _endShiftHold();
      return;
    }
    if (key.name == ActionKeyType.capslock) return;
    _safeSetState(() {
      if (key.canHold && !_pressedActionKeys.contains(key.name)) {
        _pressedActionKeys.add(key.name);
      } else {
        _pressedActionKeys.remove(key.name);
      }
    });
  }

  void _beginShiftHold() {
    setState(() {
      _shiftHeld = true;
      _typedWhileShiftHeld = false;
      if (!_capsLock) _pressedActionKeys.add(ActionKeyType.shift);
    });
  }

  void _endShiftHold() {
    if (!_shiftHeld) return;
    final typedWhileHeld = _typedWhileShiftHeld;
    setState(() {
      _shiftHeld = false;
      _typedWhileShiftHeld = false;
    });
    if (typedWhileHeld) {
      // Holding shift typed its capitals; the release is not a tap.
      setState(() {
        _lastShiftTap = null;
        _pressedActionKeys.remove(ActionKeyType.shift);
        if (_shift) _pressedActionKeys.add(ActionKeyType.shift);
      });
      return;
    }
    _handleShift(ActionKeyType.shift);
  }

  void _handleShift(String name) {
    // clock.now() so the double-tap window follows the test clock.
    final now = clock.now();
    final doubleTap =
        _lastShiftTap != null &&
        now.difference(_lastShiftTap!) <= shiftDoubleTapWindow;
    // Only a tap that arms shift from off can start a double tap. Disarming
    // and quickly re-arming, or leaving caps lock, must never lock again.
    final armsShift = !doubleTap && !_capsLock && !_shift;
    setState(() {
      _autoShift = false;
      if (name == ActionKeyType.capslock || doubleTap) {
        _capsLock = !_capsLock;
        _shift = false;
      } else if (_capsLock) {
        _capsLock = false;
        _shift = false;
      } else {
        _shift = !_shift;
      }
      _pressedActionKeys
        ..remove(ActionKeyType.shift)
        ..remove(ActionKeyType.capslock);
      if (_capsLock) {
        _pressedActionKeys.add(ActionKeyType.capslock);
      } else if (_shift) {
        _pressedActionKeys.add(ActionKeyType.shift);
      }
    });
    _lastShiftTap = armsShift && name == ActionKeyType.shift ? now : null;
  }

  /// Arms a one-shot shift at the start of a language field or sentence,
  /// the way phone keyboards do, and disarms it again when the cursor
  /// leaves such a position without a letter having been typed. Runs only
  /// with an active typing mode: `off` stays fully manual.
  void _maybeAutoShift() {
    if (_typingMode == OnscreenKeyboardTypingMode.off) return;
    if (_capsLock || _shiftHeld) return;
    final field = activeTextField;
    if (field == null) return;
    final configuration = field.fieldConfiguration;
    if (!configuration.isLanguageInput ||
        configuration.obscureText ||
        configuration.readOnly) {
      return;
    }
    final value = field.controller.value;
    if (!value.selection.isValid || !value.selection.isCollapsed) return;
    final before = value.text.substring(0, value.selection.start);
    final sentenceStart =
        before.trim().isEmpty ||
        RegExp(r'[.!?]\s+$').hasMatch(before) ||
        RegExp(r'\n\s*$').hasMatch(before);
    if (sentenceStart && !_shift) {
      setState(() {
        _shift = true;
        _autoShift = true;
        _lastShiftTap = null;
        _pressedActionKeys.add(ActionKeyType.shift);
      });
    } else if (!sentenceStart && _shift && _autoShift) {
      setState(() {
        _shift = false;
        _autoShift = false;
        _pressedActionKeys.remove(ActionKeyType.shift);
      });
    }
  }

  /// Safely call [setState] after the current frame.
  void _safeSetState(VoidCallback fn) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(fn);
    });
  }

  /// Whether the keyboard is currently visible.
  bool _visible = false;
  Timer? _focusVisibilityTimer;

  /// Whether the docked or overlay panel has reached the place its opening
  /// or closing animation moves it to, as of its last build.
  bool _panelSettled = true;

  @override
  bool get isVisible => widget.enabled && _visible;

  /// Whether the last pointer press or hardware key the app received lets a
  /// field open the keyboard by itself
  /// (see [OnscreenKeyboard.openOnTouchOnly]).
  /// Nothing has been pressed yet at start, so a field focused by the app
  /// itself stays closed.
  bool _lastInputAllowsOpen = false;

  @override
  bool allowsAutomaticOpen([PointerDeviceKind? pointerKind]) {
    if (!widget.openOnTouchOnly) return true;
    return pointerKind == null
        ? _lastInputAllowsOpen
        : _isTouchPointer(pointerKind);
  }

  static bool _isTouchPointer(PointerDeviceKind kind) => switch (kind) {
    PointerDeviceKind.touch ||
    PointerDeviceKind.stylus ||
    PointerDeviceKind.invertedStylus => true,
    PointerDeviceKind.mouse ||
    PointerDeviceKind.trackpad ||
    PointerDeviceKind.unknown => false,
  };

  /// Records how every press anywhere in the app happened. Runs as a global
  /// pointer route, so it sees the press before the focus change it causes
  /// is reported to the fields.
  void _recordPointerInput(PointerEvent event) {
    if (event is PointerDownEvent) {
      _lastInputAllowsOpen = _isTouchPointer(event.kind);
    }
  }

  /// Keys that only change how another key acts; pressing one alone neither
  /// counts as typing on a hardware keyboard nor closes the keyboard.
  static final Set<LogicalKeyboardKey> _modifierKeys = {
    ...LogicalKeyboardKey.expandSynonyms({
      LogicalKeyboardKey.shift,
      LogicalKeyboardKey.control,
      LogicalKeyboardKey.alt,
      LogicalKeyboardKey.meta,
    }),
    LogicalKeyboardKey.shift,
    LogicalKeyboardKey.control,
    LogicalKeyboardKey.alt,
    LogicalKeyboardKey.meta,
    LogicalKeyboardKey.altGraph,
    LogicalKeyboardKey.capsLock,
    LogicalKeyboardKey.numLock,
    LogicalKeyboardKey.scrollLock,
    LogicalKeyboardKey.fn,
    LogicalKeyboardKey.fnLock,
  };

  /// Editing and navigation keys that close the keyboard like a typed
  /// character does.
  static final Set<LogicalKeyboardKey> _editingKeys = {
    LogicalKeyboardKey.backspace,
    LogicalKeyboardKey.delete,
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.numpadEnter,
    LogicalKeyboardKey.tab,
    LogicalKeyboardKey.space,
    LogicalKeyboardKey.arrowLeft,
    LogicalKeyboardKey.arrowRight,
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.home,
    LogicalKeyboardKey.end,
    LogicalKeyboardKey.pageUp,
    LogicalKeyboardKey.pageDown,
  };

  /// A hardware key press: the operator types on a real keyboard. With
  /// [OnscreenKeyboard.openOnTouchOnly], a text or editing key closes the
  /// open keyboard. The key is never consumed, so the focused field still
  /// receives it.
  bool _onHardwareKey(KeyEvent event) {
    if (event is! KeyDownEvent) return false;
    if (_modifierKeys.contains(event.logicalKey)) return false;
    _lastInputAllowsOpen = false;
    final typesOrEdits =
        (event.character?.isNotEmpty ?? false) ||
        _editingKeys.contains(event.logicalKey);
    if (widget.openOnTouchOnly && mounted && _visible && typesOrEdits) {
      close();
    }
    return false;
  }

  @override
  void open() {
    if (!widget.enabled) return;
    setState(() => _visible = true);
    _ensureActiveFieldVisible();
  }

  void _ensureActiveFieldVisible() {
    if (!_usesPhonePresentation) return;
    final field = activeTextField;
    if (field == null) return;
    final reducedMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    _focusVisibilityTimer?.cancel();
    _focusVisibilityTimer = Timer(
      reducedMotion ? Duration.zero : const Duration(milliseconds: 190),
      () {
        _focusVisibilityTimer = null;
        _whenPanelSettled(
          () => unawaited(_scrollFieldVisible(field, reducedMotion)),
        );
      },
    );
  }

  /// Runs [check] once the panel stands where it is going, plus one frame.
  ///
  /// The timer above only says the opening animation should be over. On a
  /// slow screen the first frame after the tap can take longer than the
  /// whole animation: the field was then checked against the keyboard's
  /// final place before the keyboard had moved in, and before a page that
  /// makes room for the keyboard had moved its field above it. The keyboard
  /// found the field covered and jumped above it (tapx-main-frontend nightly
  /// 2026-12-10). The extra frame lets a page that measures its own place
  /// after layout make room first.
  void _whenPanelSettled(VoidCallback check) {
    var settledFrames = 0;
    void afterFrame(Duration _) {
      if (!mounted || !_visible) return;
      settledFrames = _panelSettled ? settledFrames + 1 : 0;
      if (settledFrames >= 2) {
        check();
        return;
      }
      WidgetsBinding.instance
        ..addPostFrameCallback(afterFrame)
        ..scheduleFrame();
    }

    WidgetsBinding.instance
      ..addPostFrameCallback(afterFrame)
      ..scheduleFrame();
  }

  Future<void> _scrollFieldVisible(
    OnscreenKeyboardFieldState field,
    bool reducedMotion,
  ) async {
    if (!mounted ||
        field != activeTextField ||
        !field.focusNode.hasFocus ||
        field is! State) {
      return;
    }
    final fieldState = field as State;
    if (!fieldState.mounted) return;
    final renderObject = fieldState.context.findRenderObject();
    final scrollable = Scrollable.maybeOf(
      fieldState.context,
      axis: Axis.vertical,
    );
    if (renderObject == null) return;
    if (widget.presentation == OnscreenKeyboardPresentation.overlay &&
        renderObject is RenderBox) {
      final surface = _phoneSurfaceKey.currentContext?.findRenderObject();
      if (surface is RenderBox) {
        final panelHeight = _phonePanelHeight(context, _resolveLayout());
        if (scrollable != null) {
          final fieldBottom = renderObject
              .localToGlobal(
                Offset(0, renderObject.size.height),
                ancestor: surface,
              )
              .dy;
          final keyboardTop = _overlayTop(
            surface.size.height,
            panelHeight,
            _overlayVerticalPosition,
          );
          // Never past the top of the field's own list: what stands above
          // the list (tabs, a header) would hide it. A field that does not
          // fit this way is uncovered by moving the keyboard below.
          final viewport = scrollable.context.findRenderObject();
          final fieldTop = renderObject
              .localToGlobal(Offset.zero, ancestor: surface)
              .dy;
          final roomAbove = viewport is RenderBox && viewport.attached
              ? fieldTop -
                    viewport.localToGlobal(Offset.zero, ancestor: surface).dy
              : double.infinity;
          final overlap = math.min(
            fieldBottom - (keyboardTop - _fieldClearance),
            roomAbove,
          );
          if (overlap > 0) {
            final target = (scrollable.position.pixels + overlap).clamp(
              scrollable.position.minScrollExtent,
              scrollable.position.maxScrollExtent,
            );
            // A scroll animation refuses a zero duration, so reduced motion
            // jumps straight to the target instead. The field's new place is
            // known only after the next layout, which the check below reads.
            if (reducedMotion) {
              scrollable.position.jumpTo(target);
              await WidgetsBinding.instance.endOfFrame;
            } else {
              await scrollable.position.animateTo(
                target,
                duration: const Duration(milliseconds: 180),
                curve: const Cubic(.23, 1, .32, 1),
              );
            }
          }
        }
        _keepFieldClearOfOverlay(field, renderObject, surface, panelHeight);
        return;
      }
    }
    if (scrollable == null) return;
    await scrollable.position.ensureVisible(
      renderObject,
      duration: reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 180),
      curve: const Cubic(.23, 1, .32, 1),
      alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
    );
  }

  /// Space kept between a focused field and the overlay keyboard.
  static const double _fieldClearance = 12;

  /// Moves the overlay keyboard off a focused field that scrolling could not
  /// uncover, e.g. a field in a bar fixed to the bottom of the screen.
  ///
  /// The keyboard goes to the nearest position above or below the field where
  /// it covers no part of it. This placement is temporary: the operator's own
  /// position comes back when the keyboard closes or the next focused field
  /// does not need it, and dragging the keyboard keeps the place it was
  /// dragged to.
  void _keepFieldClearOfOverlay(
    OnscreenKeyboardFieldState field,
    RenderBox fieldBox,
    RenderBox surface,
    double panelHeight,
  ) {
    if (!mounted || field != activeTextField || !fieldBox.attached) return;
    final fieldTop = fieldBox.localToGlobal(Offset.zero, ancestor: surface).dy;
    final fieldBottom = fieldBox
        .localToGlobal(Offset(0, fieldBox.size.height), ancestor: surface)
        .dy;
    final surfaceHeight = surface.size.height;
    final travel = math.max(0, surfaceHeight - panelHeight).toDouble();
    bool covers(double top) =>
        fieldBottom > top - _fieldClearance &&
        fieldTop < top + panelHeight + _fieldClearance;
    final preferredTop = _overlayTop(
      surfaceHeight,
      panelHeight,
      _overlayVerticalPosition,
    );
    double? clearance;
    if (travel > 0 && covers(preferredTop)) {
      final aboveTop = fieldTop - _fieldClearance - panelHeight;
      final belowTop = fieldBottom + _fieldClearance;
      final candidates =
          [
            if (aboveTop >= 0) aboveTop,
            if (belowTop <= travel) belowTop,
          ]..sort(
            (a, b) =>
                (a - preferredTop).abs().compareTo((b - preferredTop).abs()),
          );
      if (candidates.isNotEmpty) clearance = candidates.first / travel;
    }
    if (clearance != _fieldClearancePosition) {
      setState(() => _fieldClearancePosition = clearance);
    }
  }

  @override
  void close() {
    _focusVisibilityTimer?.cancel();
    detachTextField();
    setState(() {
      _visible = false;
      _fieldClearancePosition = null;
    });
  }

  @override
  void hide() {
    _focusVisibilityTimer?.cancel();
    setState(() {
      _visible = false;
      _fieldClearancePosition = null;
    });
  }

  @override
  Locale get locale => _locale;

  @override
  OnscreenKeyboardTypingMode get typingMode => _typingMode;

  @override
  void setLocale(Locale locale) {
    if (_locale == locale) return;
    setState(() {
      _locale = locale;
      _ensureValidMode();
      _suggestions = const [];
      _suggestionPrefix = null;
    });
    unawaited(_refreshSuggestions());
  }

  @override
  void switchLocale() => setLocale(
    _locale.languageCode.toLowerCase() == 'en'
        ? const Locale('de')
        : const Locale('en'),
  );

  @override
  void setTypingMode(OnscreenKeyboardTypingMode mode) {
    if (_typingMode == mode) return;
    setState(() {
      _typingMode = mode;
      if (mode == OnscreenKeyboardTypingMode.off) {
        _suggestions = const [];
        _suggestionPrefix = null;
        if (_autoShift) {
          _shift = false;
          _autoShift = false;
          _pressedActionKeys.remove(ActionKeyType.shift);
        }
      }
    });
    if (mode != OnscreenKeyboardTypingMode.off) _maybeAutoShift();
    unawaited(_refreshSuggestions());
  }

  @override
  bool undoLastCorrection() {
    final controller = activeTextField?.controller;
    if (controller == null ||
        _correctionBefore == null ||
        controller.value != _correctionAfter) {
      return false;
    }
    final before = _correctionBefore!;
    final original = _correctionOriginal;
    final replacement = _correctionReplacement;
    controller.value = before;
    activeTextField?.onChanged?.call(before.text);
    if (original != null &&
        replacement != null &&
        widget.languageModel is OnscreenKeyboardCorrectionLearningModel &&
        (activeTextField?.fieldConfiguration.allowsLearning ?? false)) {
      unawaited(
        (widget.languageModel! as OnscreenKeyboardCorrectionLearningModel)
            .recordCorrectionOutcome(
              locale: _locale,
              original: original,
              replacement: replacement,
              accepted: false,
            ),
      );
    }
    _clearCorrectionUndo();
    unawaited(_refreshSuggestions());
    return true;
  }

  bool _undoLastSwipe() {
    final controller = activeTextField?.controller;
    if (controller == null ||
        _swipeBefore == null ||
        controller.value != _swipeAfter) {
      return false;
    }
    final before = _swipeBefore!;
    controller.value = before;
    activeTextField?.onChanged?.call(before.text);
    _clearSwipeUndo();
    unawaited(_refreshSuggestions());
    return true;
  }

  void _clearSwipeUndoUnlessCurrent() {
    final controller = activeTextField?.controller;
    if (_swipeAfter != null && controller?.value != _swipeAfter) {
      _clearSwipeUndo();
    }
  }

  void _clearSwipeUndo() {
    _swipeBefore = null;
    _swipeAfter = null;
    _lastSwipeGesture = null;
    _lastSwipeSuggestions = const [];
  }

  @override
  Future<void> forgetSuggestion(OnscreenKeyboardSuggestion suggestion) async {
    final model = widget.languageModel;
    if (model == null ||
        model is! OnscreenKeyboardSuggestionPersonalizationModel) {
      return;
    }
    await (model as OnscreenKeyboardSuggestionPersonalizationModel).forgetWord(
      locale: _locale,
      word: suggestion.word,
    );
    await _refreshSuggestions();
  }

  void _moveCursor(int characters) {
    final controller = activeTextField?.controller;
    if (controller == null || !controller.selection.isValid) return;
    final base = controller.selection.extentOffset;
    final target = (base + characters).clamp(0, controller.text.length);
    controller.selection = TextSelection.collapsed(offset: target);
    _clearCorrectionUndo();
    _clearSwipeUndo();
    unawaited(_refreshSuggestions());
  }

  void _deletePreviousWord() {
    final controller = activeTextField?.controller;
    if (controller == null || !controller.selection.isValid) return;
    if (!controller.selection.isCollapsed) {
      _replaceRange(controller.selection.start, controller.selection.end, '');
      return;
    }
    final end = controller.selection.start;
    if (end == 0) return;
    var start = end;
    while (start > 0 && RegExp(r'\s').hasMatch(controller.text[start - 1])) {
      start--;
    }
    final isWord = RegExp(r"[\p{L}\p{M}\p{N}'’-]", unicode: true);
    while (start > 0 && isWord.hasMatch(controller.text[start - 1])) {
      start--;
    }
    if (start == end) start--;
    _replaceRange(start, end, '');
    _clearCorrectionUndo();
    _clearSwipeUndo();
    unawaited(_refreshSuggestions());
  }

  @override
  void setAlignment(Alignment alignment) {
    _alignListener.value = ((alignment.x + 1) / 2, (alignment.y + 1) / 2);
    final overlayPosition = ((alignment.y + 1) / 2).clamp(0.0, 1.0);
    if (_overlayVerticalPosition != overlayPosition ||
        _fieldClearancePosition != null) {
      setState(() {
        _overlayVerticalPosition = overlayPosition;
        _fieldClearancePosition = null;
      });
    }
  }

  @override
  void moveToTop() => setAlignment(Alignment.topCenter);

  @override
  void moveToBottom() => setAlignment(Alignment.bottomCenter);

  @override
  void attachTextField(OnscreenKeyboardFieldState state) {
    _activeTextField.value = state;
    _ensureValidMode();
    _maybeAutoShift();
    if (_visible) _ensureActiveFieldVisible();
    unawaited(_refreshSuggestions());
  }

  @override
  void detachTextField([OnscreenKeyboardFieldState? state]) {
    if (state == null || state == activeTextField) {
      _activeTextField.value = null;
      _requestToken?.cancel();
      _suggestions = const [];
      _suggestionPrefix = null;
    }
  }

  final _activeTextField = ValueNotifier<OnscreenKeyboardFieldState?>(null);

  OnscreenKeyboardFieldState? get activeTextField => _activeTextField.value;

  /// List of raw key down listeners.
  final _rawKeyDownListeners = ObserverList<OnscreenKeyboardListener>();

  @override
  void addRawKeyDownListener(OnscreenKeyboardListener listener) {
    _rawKeyDownListeners.add(listener);
  }

  @override
  void removeRawKeyDownListener(OnscreenKeyboardListener listener) {
    _rawKeyDownListeners.remove(listener);
  }

  /// Returns the default keyboard layout based on the current platform.
  bool get _usesPhonePresentation =>
      widget.presentation == OnscreenKeyboardPresentation.docked ||
      widget.presentation == OnscreenKeyboardPresentation.overlay;

  KeyboardLayout _getDefaultLayout() => _usesPhonePresentation
      ? PhoneKeyboardLayout(
          locale: _locale,
          fieldConfiguration: activeTextField?.fieldConfiguration,
        )
      : switch (defaultTargetPlatform) {
          TargetPlatform.android ||
          TargetPlatform.iOS ||
          TargetPlatform.fuchsia => const MobileKeyboardLayout(),
          TargetPlatform.macOS ||
          TargetPlatform.windows ||
          TargetPlatform.linux => const DesktopKeyboardLayout(),
        };

  /// The resolved layout used by the keyboard.
  KeyboardLayout _resolveLayout() =>
      widget.layoutResolver?.call(
        context,
        _locale,
        activeTextField?.fieldConfiguration,
      ) ??
      widget.layout ??
      _getDefaultLayout();

  /// The current active keyboard mode (e.g., "alphabetic", "symbols").
  ///
  /// This determines which layout mode from [KeyboardLayout.modes] is used.
  String _mode = '';

  void _ensureValidMode() {
    final modes = _resolveLayout().modes;
    if (!modes.containsKey(_mode)) _mode = modes.keys.first;
  }

  @override
  void switchMode() {
    final modes = layout.modes.keys.toList();
    final i = modes.indexOf(_mode);
    setState(() => _mode = modes[(i + 1) % modes.length]);
  }

  @override
  void setModeNamed(String modeName) {
    if (_mode == modeName) return;

    if (layout.modes.containsKey(modeName)) {
      setState(() {
        _mode = modeName;
      });
    } else {
      debugPrint(
        "OnScreenKeyboard: Keyboard mode '$modeName' "
        'not found on the KeyboardLayout.',
      );
    }
  }

  Future<void> _refreshSuggestions() async {
    final model = widget.languageModel;
    final field = activeTextField;
    _requestToken?.cancel();
    if (model == null ||
        field == null ||
        _typingMode == OnscreenKeyboardTypingMode.off ||
        !field.fieldConfiguration.allowsSuggestions) {
      _suggestionPrefix = null;
      if (mounted && _suggestions.isNotEmpty) {
        setState(() => _suggestions = const []);
      }
      return;
    }
    final token = OnscreenKeyboardCancellationToken();
    _requestToken = token;
    final words = _wordsBeforeCursor(includeCurrent: false);
    final range = _currentWordRange(field.controller.value);
    final prefix = field.controller.text.substring(range.start, range.end);
    try {
      final result = await model.suggestions(
        OnscreenKeyboardSuggestionRequest(
          locale: _locale,
          prefix: prefix,
          previousWord: words.isEmpty ? null : words.last,
          previousPreviousWord: words.length < 2
              ? null
              : words[words.length - 2],
          tapSamples: List.unmodifiable(_tapSamples),
          keyCenters: _keyCenters,
          cancellationToken: token,
        ),
      );
      if (!mounted || token.isCancelled || token != _requestToken) return;
      setState(() {
        _suggestions = result;
        _suggestionPrefix = prefix;
      });
    } on OnscreenKeyboardRequestCancelled {
      // A newer edit superseded this request.
    }
  }

  Future<void> _previewSwipeData(OnscreenKeyboardSwipeData data) =>
      _decodeSwipe(
        data.trace,
        points: data.points,
        keyCenters: data.keyCenters,
        commit: false,
      );

  bool get _swipeEnabled =>
      widget.swipeTypingEnabled &&
      _typingMode != OnscreenKeyboardTypingMode.off &&
      (activeTextField?.fieldConfiguration.allowsSuggestions ?? false) &&
      widget.languageModel is OnscreenKeyboardSwipeModel;

  void _handleTapSample(OnscreenKeyboardTapSample sample) {
    final field = activeTextField;
    if (field == null ||
        _typingMode == OnscreenKeyboardTypingMode.off ||
        !field.fieldConfiguration.allowsSuggestions) {
      return;
    }
    final range = _currentWordRange(field.controller.value);
    final prefix = field.controller.text.substring(range.start, range.end);
    if (prefix.isEmpty) return;
    _tapSamples.add(sample);
    if (_tapSamples.length > prefix.characters.length) {
      _tapSamples.removeRange(0, _tapSamples.length - prefix.characters.length);
    }
    _keyCenters = {
      ..._keyCenters,
      ...sample.keyCenters,
      sample.character.toLowerCase(): sample.keyCenter,
    };
    unawaited(_refreshSuggestions());
  }

  Future<void> _handleSwipeData(OnscreenKeyboardSwipeData data) => _decodeSwipe(
    data.trace,
    points: data.points,
    keyCenters: data.keyCenters,
    commit: true,
  );

  Future<void> _decodeSwipe(
    List<String> trace, {
    required bool commit,
    List<Offset> points = const [],
    Map<String, Offset> keyCenters = const {},
  }) async {
    final model = widget.languageModel;
    final field = activeTextField;
    if (field == null ||
        _typingMode == OnscreenKeyboardTypingMode.off ||
        !field.fieldConfiguration.allowsSuggestions) {
      return;
    }
    final swipeModel = switch (model) {
      final OnscreenKeyboardSwipeModel value => value,
      _ => null,
    };
    if (swipeModel == null) return;
    _requestToken?.cancel();
    final token = OnscreenKeyboardCancellationToken();
    _requestToken = token;
    final words = _wordsBeforeCursor(includeCurrent: false);
    try {
      final result = await swipeModel.decodeSwipe(
        OnscreenKeyboardSwipeRequest(
          locale: _locale,
          trace: trace,
          previousWord: words.isEmpty ? null : words.last,
          previousPreviousWord: words.length < 2
              ? null
              : words[words.length - 2],
          cancellationToken: token,
          points: points,
          keyCenters: keyCenters,
          onDiagnostic: commit ? widget.onSwipeDiagnostic : null,
        ),
      );
      if (!mounted || token.isCancelled || token != _requestToken) return;
      if (result.isNotEmpty) {
        _lastSwipeGesture = OnscreenKeyboardSwipeData(
          trace: List.unmodifiable(trace),
          points: List.unmodifiable(points),
          keyCenters: Map.unmodifiable(keyCenters),
        );
        _lastSwipeSuggestions = result;
        if (commit) {
          final margin = result.length < 2
              ? result.first.score
              : result.first.score - result[1].score;
          if (result.first.confidence >= widget.minimumSwipeConfidence &&
              margin >= widget.minimumSwipeScoreMargin) {
            _swipeBefore = field.controller.value;
            _insertText(
              '${_casedWord(result.first.word)} ',
              replaceCurrentWord: true,
            );
            _swipeAfter = field.controller.value;
            _consumeShiftAfterWord();
          }
        }
        setState(() => _suggestions = result);
      }
    } on OnscreenKeyboardRequestCancelled {
      // A newer gesture superseded this request.
    }
  }

  void _acceptSuggestion(OnscreenKeyboardSuggestion suggestion) {
    final previousWords = _wordsBeforeCursor(includeCurrent: false);
    final previous = previousWords.isEmpty ? null : previousWords.last;
    final previousPrevious = previousWords.length < 2
        ? null
        : previousWords[previousWords.length - 2];
    final isSwipeAlternative = _lastSwipeSuggestions.contains(suggestion);
    if (isSwipeAlternative &&
        _swipeBefore != null &&
        activeTextField?.controller.value == _swipeAfter) {
      activeTextField!.controller.value = _swipeBefore!;
    }
    _insertText('${_casedWord(suggestion.word)} ', replaceCurrentWord: true);
    _consumeShiftAfterWord();
    if (isSwipeAlternative &&
        _lastSwipeGesture != null &&
        widget.languageModel is OnscreenKeyboardSwipeLearningModel) {
      unawaited(
        (widget.languageModel! as OnscreenKeyboardSwipeLearningModel)
            .learnSwipeGesture(
              locale: _locale,
              word: suggestion.word,
              gesture: _lastSwipeGesture!,
            ),
      );
    }
    _clearSwipeUndo();
    if (activeTextField?.fieldConfiguration.allowsLearning ?? false) {
      final model = widget.languageModel;
      if (model != null && model is OnscreenKeyboardContextLanguageModel) {
        unawaited(
          (model as OnscreenKeyboardContextLanguageModel).learnAcceptedContext(
            locale: _locale,
            word: suggestion.word,
            previousWord: previous,
            previousPreviousWord: previousPrevious,
          ),
        );
      } else {
        unawaited(
          model?.learnAcceptedWord(
                locale: _locale,
                word: suggestion.word,
                previousWord: previous,
              ) ??
              Future<void>.value(),
        );
      }
    }
    unawaited(_refreshSuggestions());
  }

  TextRange _currentWordRange(TextEditingValue value) {
    if (!value.selection.isValid ||
        value.selection.start < 0 ||
        value.selection.end < 0) {
      return TextRange.collapsed(value.text.length);
    }
    var start = value.selection.start;
    var end = value.selection.end;
    final isWord = RegExp(r"[\p{L}\p{M}'’-]", unicode: true);
    while (start > 0 && isWord.hasMatch(value.text[start - 1])) {
      start--;
    }
    while (end < value.text.length && isWord.hasMatch(value.text[end])) {
      end++;
    }
    return TextRange(start: start, end: end);
  }

  List<String> _wordsBeforeCursor({bool includeCurrent = true}) {
    final controller = activeTextField?.controller;
    if (controller == null) return const [];
    if (!controller.selection.isValid || controller.selection.start < 0) {
      return RegExp(r"[\p{L}\p{M}'’-]+", unicode: true)
          .allMatches(controller.text)
          .map((match) => match.group(0)!)
          .toList(growable: false);
    }
    var end = controller.selection.start;
    if (!includeCurrent) end = _currentWordRange(controller.value).start;
    return RegExp(r"[\p{L}\p{M}'’-]+", unicode: true)
        .allMatches(controller.text.substring(0, end))
        .map((match) => match.group(0)!)
        .toList(growable: false);
  }

  Widget _buildSuggestionBar(BuildContext context, {Widget? overlayHandle}) {
    if (overlayHandle != null) {
      return SizedBox(
        height: widget.suggestionBarHeight,
        child: Stack(
          alignment: Alignment.center,
          children: [
            _buildSuggestionBar(context),
            SizedBox(width: 72, child: overlayHandle),
          ],
        ),
      );
    }
    final undo = _correctionBefore == null ? null : undoLastCorrection;
    if (widget.suggestionBarBuilder case final builder?) {
      return SizedBox(
        height: widget.suggestionBarHeight,
        child: builder(context, _suggestions, _acceptSuggestion, undo),
      );
    }
    final predictions = Row(
      children: [
        if (undo != null)
          IconButton(
            onPressed: undo,
            icon: const Icon(Icons.undo_rounded),
            tooltip: 'Undo correction',
          ),
        for (final suggestion in _suggestions.take(3))
          Expanded(
            child: TextButton(
              onPressed: () => _acceptSuggestion(suggestion),
              onLongPress: () => forgetSuggestion(suggestion),
              child: Text(
                suggestion.word,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15),
              ),
            ),
          ),
        if (_suggestions.isEmpty) const Spacer(),
      ],
    );
    final controls = Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        IconButton(
          onPressed: switchLocale,
          icon: const Icon(Icons.language_rounded),
          tooltip: _locale.languageCode.toUpperCase(),
        ),
        IconButton(
          onPressed: hide,
          icon: const Icon(Icons.keyboard_hide_rounded),
          tooltip: 'Hide keyboard',
        ),
      ],
    );
    return SizedBox(
      height: widget.suggestionBarHeight,
      child: Row(
        children: [
          Expanded(child: predictions),
          if (widget.presentation == OnscreenKeyboardPresentation.overlay &&
              widget.overlayDragEnabled)
            const SizedBox(width: 72),
          Expanded(child: controls),
        ],
      ),
    );
  }

  double _phonePanelHeight(
    BuildContext context,
    KeyboardLayout resolvedLayout,
  ) {
    final media = MediaQuery.of(context);
    final controlBarHeight = widget.showControlBar
        ? widget.suggestionBarHeight
        : 0.0;
    final dragHandleHeight =
        widget.presentation == OnscreenKeyboardPresentation.overlay &&
            widget.overlayDragEnabled &&
            !widget.showControlBar
        ? _overlayDragHandleHeight
        : 0.0;
    final chromeHeight = controlBarHeight + dragHandleHeight;
    final legacyChromeHeight = widget.showControlBar ? 44.0 : 0.0;
    final additionalChrome = math
        .max(0, chromeHeight - legacyChromeHeight)
        .toDouble();
    final legacyMaximum = math.min(media.size.height * .55, 440).toDouble();
    final maximumHeight = math.min(
      media.size.height * .65,
      legacyMaximum + additionalChrome,
    );
    final minimumHeight = math.min(maximumHeight, 270 + additionalChrome);
    final calculatedHeight =
        (media.size.width / resolvedLayout.aspectRatio + chromeHeight).clamp(
          minimumHeight,
          maximumHeight,
        );
    return widget.dockedHeight?.call(context) ?? calculatedHeight;
  }

  Widget _buildDocked(BuildContext context, KeyboardLayout resolvedLayout) {
    final media = MediaQuery.of(context);
    final reducedMotion = media.disableAnimations;
    final keyboardVisible = widget.enabled && _visible;
    final targetHeight = _phonePanelHeight(context, resolvedLayout);
    return TweenAnimationBuilder<double>(
      duration: reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 180),
      curve: const Cubic(.23, 1, .32, 1),
      tween: Tween(end: keyboardVisible ? targetHeight : 0),
      // Built once per keyboard build, not per slide frame: the tween only
      // moves it. The Builder keeps reading the keyboard theme below this
      // state.
      child: Builder(
        builder: (context) => _buildDockedPanel(context, resolvedLayout),
      ),
      builder: (context, inset, panel) {
        _panelSettled = inset == (keyboardVisible ? targetHeight : 0);
        return Stack(
          key: _phoneSurfaceKey,
          fit: StackFit.expand,
          children: [
            MediaQuery(
              data: media,
              child: Padding(
                padding: EdgeInsets.only(bottom: inset),
                child: OnscreenKeyboardObscuredArea(
                  rect: Rect.zero,
                  child: widget.child,
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: ClipRect(
                child: SizedBox(
                  width: double.infinity,
                  height: inset,
                  child: OverflowBox(
                    alignment: Alignment.topCenter,
                    minHeight: targetHeight,
                    maxHeight: targetHeight,
                    child: panel,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  double _overlayTop(
    double surfaceHeight,
    double panelHeight,
    double position,
  ) => math.max(0, surfaceHeight - panelHeight) * position;

  /// Where the overlay keyboard is shown: the place the operator chose, or
  /// for now the place that keeps a fixed focused field uncovered.
  double get _effectiveOverlayPosition =>
      _fieldClearancePosition ?? _overlayVerticalPosition;

  /// Sets the operator's own keyboard position; it replaces a temporary
  /// placement made to uncover a field.
  void _setOverlayVerticalPosition(double position) {
    final next = position.clamp(0.0, 1.0);
    if (next == _overlayVerticalPosition && _fieldClearancePosition == null) {
      return;
    }
    setState(() {
      _overlayVerticalPosition = next;
      _fieldClearancePosition = null;
    });
  }

  void _endOverlayDrag() {
    _draggingListener.value = false;
    _ensureActiveFieldVisible();
  }

  String _overlayPositionLabel(double delta) {
    final position = (_effectiveOverlayPosition + delta).clamp(0.0, 1.0);
    return '${(position * 100).round()}% from top';
  }

  Widget _buildOverlayDragHandle(BuildContext context, double availableTravel) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Move keyboard',
      value: _overlayPositionLabel(0),
      increasedValue: _overlayPositionLabel(.1),
      decreasedValue: _overlayPositionLabel(-.1),
      slider: true,
      onIncrease: () {
        _setOverlayVerticalPosition(_effectiveOverlayPosition + .1);
        _ensureActiveFieldVisible();
      },
      onDecrease: () {
        _setOverlayVerticalPosition(_effectiveOverlayPosition - .1);
        _ensureActiveFieldVisible();
      },
      child: ValueListenableBuilder<bool>(
        valueListenable: _draggingListener,
        builder: (context, dragging, child) => MouseRegion(
          cursor: dragging
              ? SystemMouseCursors.grabbing
              : SystemMouseCursors.grab,
          child: GestureDetector(
            key: const ValueKey('onscreen_keyboard_overlay_drag_handle'),
            behavior: HitTestBehavior.opaque,
            onVerticalDragStart: (_) => _draggingListener.value = true,
            onVerticalDragCancel: _endOverlayDrag,
            onVerticalDragUpdate: (details) {
              if (availableTravel <= 0) return;
              _setOverlayVerticalPosition(
                _effectiveOverlayPosition + details.delta.dy / availableTravel,
              );
            },
            onVerticalDragEnd: (_) => _endOverlayDrag(),
            child: child,
          ),
        ),
        child: SizedBox(
          height: widget.showControlBar
              ? widget.suggestionBarHeight
              : _overlayDragHandleHeight,
          width: double.infinity,
          child: Center(
            child: ExcludeSemantics(
              child:
                  widget.dragHandle ??
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.onSurfaceVariant.withValues(alpha: .65),
                      borderRadius: BorderRadius.circular(2),
                    ),
                    child: const SizedBox(width: 40, height: 4),
                  ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverlay(BuildContext context, KeyboardLayout resolvedLayout) {
    final media = MediaQuery.of(context);
    final reducedMotion = media.disableAnimations;
    final keyboardVisible = widget.enabled && _visible;
    final targetHeight = _phonePanelHeight(context, resolvedLayout);
    final availableTravel = math
        .max(0, media.size.height - targetHeight)
        .toDouble();
    final restingTranslation =
        -availableTravel * (1 - _effectiveOverlayPosition);
    return TweenAnimationBuilder<double>(
      duration: reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 180),
      curve: const Cubic(.23, 1, .32, 1),
      tween: Tween(end: keyboardVisible ? 1 : 0),
      // Built once per keyboard build, not per slide frame: the tween only
      // moves it and updates the covered area. The Builder keeps reading the
      // keyboard theme below this state.
      child: Builder(
        builder: (context) => _buildDockedPanel(
          context,
          resolvedLayout,
          overlayHandle: widget.overlayDragEnabled
              ? _buildOverlayDragHandle(context, availableTravel)
              : null,
        ),
      ),
      builder: (context, progress, panel) => LayoutBuilder(
        builder: (context, constraints) {
          _panelSettled = progress == (keyboardVisible ? 1 : 0);
          final translation =
              restingTranslation +
              (targetHeight - restingTranslation) * (1 - progress);
          final surfaceHeight = constraints.maxHeight;
          final panelTop = surfaceHeight - targetHeight + translation;
          final coveredTop = panelTop.clamp(0.0, surfaceHeight);
          final coveredBottom = (panelTop + targetHeight).clamp(
            0.0,
            surfaceHeight,
          );
          final covered = coveredBottom > coveredTop
              ? Rect.fromLTRB(
                  0,
                  coveredTop,
                  constraints.maxWidth,
                  coveredBottom,
                )
              : Rect.zero;
          return _buildOverlaySurface(
            panel!,
            media: media,
            covered: covered,
            translation: translation,
            targetHeight: targetHeight,
            keyboardVisible: keyboardVisible,
          );
        },
      ),
    );
  }

  Widget _buildOverlaySurface(
    Widget panel, {
    required MediaQueryData media,
    required Rect covered,
    required double translation,
    required double targetHeight,
    required bool keyboardVisible,
  }) => Stack(
    key: _phoneSurfaceKey,
    fit: StackFit.expand,
    children: [
      OnscreenKeyboardObscuredArea(
        rect: covered,
        child: MediaQuery(data: media, child: widget.child),
      ),
      Align(
        alignment: Alignment.bottomCenter,
        child: Transform.translate(
          offset: Offset(0, translation),
          child: SizedBox(
            width: double.infinity,
            height: targetHeight,
            child: ClipRect(
              child: IgnorePointer(
                ignoring: !keyboardVisible,
                child: ExcludeSemantics(
                  excluding: !keyboardVisible,
                  child: panel,
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );

  Widget _buildDockedPanel(
    BuildContext context,
    KeyboardLayout resolvedLayout, {
    Widget? overlayHandle,
  }) {
    final theme = context.theme;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: _KeyboardTapRegion(
        child: ColoredBox(
          color: theme.color ?? Theme.of(context).colorScheme.surfaceContainer,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: theme.padding ?? EdgeInsets.zero,
              child: Column(
                children: [
                  if (!widget.showControlBar) ?overlayHandle,
                  if (widget.showControlBar)
                    _buildSuggestionBar(context, overlayHandle: overlayHandle),
                  Expanded(
                    child: RawOnscreenKeyboard(
                      aspectRatio: widget.aspectRatio,
                      fillAvailableSpace: true,
                      onKeyDown: _onKeyDown,
                      onKeyUp: _onKeyUp,
                      onAlternate: _insertText,
                      onSpaceCursorMove:
                          widget.editingGestures.spaceCursorControl
                          ? _moveCursor
                          : null,
                      onDeleteWord: widget.editingGestures.wordDelete
                          ? _deletePreviousWord
                          : null,
                      onTapSample: _handleTapSample,
                      onSwipeData: _swipeEnabled ? _handleSwipeData : null,
                      onSwipeDataUpdate: _swipeEnabled
                          ? _previewSwipeData
                          : null,
                      feedback: widget.feedback,
                      layout: resolvedLayout,
                      mode: _mode,
                      pressedActionKeys: _pressedActionKeys,
                      showSecondary: _showSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  final GlobalKey _keyboardKey = GlobalKey();
  final GlobalKey _phoneSurfaceKey = GlobalKey();
  static const double _overlayDragHandleHeight = 28;
  double _overlayVerticalPosition = 1;

  /// Temporary overlay position that keeps a fixed focused field uncovered;
  /// null while the keyboard sits where the operator placed it.
  double? _fieldClearancePosition;

  /// Alignment of the keyboard
  final ValueNotifier<(double, double)> _alignListener = ValueNotifier((.5, 1));

  /// Whether the keyboard is currently being dragged.
  final ValueNotifier<bool> _draggingListener = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    GestureBinding.instance.pointerRouter.addGlobalRoute(_recordPointerInput);
    HardwareKeyboard.instance.addHandler(_onHardwareKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onHardwareKey);
    GestureBinding.instance.pointerRouter.removeGlobalRoute(
      _recordPointerInput,
    );
    _requestToken?.cancel();
    _focusVisibilityTimer?.cancel();
    _activeTextField.dispose();
    _alignListener.dispose();
    _draggingListener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final resolvedLayout = _resolveLayout();
    final resolvedTheme =
        widget.theme ??
        (_usesPhonePresentation
            ? OnscreenKeyboardThemeData.phone(context)
            : const OnscreenKeyboardThemeData());
    if (!resolvedLayout.modes.containsKey(_mode)) {
      _mode = resolvedLayout.modes.keys.first;
    }
    assert(
      resolvedLayout.modes.isNotEmpty,
      'Keyboard layout must have at least one mode defined.',
    );

    return _OnscreenKeyboardProvider(
      state: this,
      child: OnscreenKeyboardTheme(
        data: resolvedTheme,
        child: switch (widget.presentation) {
          OnscreenKeyboardPresentation.docked => _RetargetableOverlay(
            child: _buildDocked(context, resolvedLayout),
          ),
          OnscreenKeyboardPresentation.overlay => _RetargetableOverlay(
            child: _buildOverlay(context, resolvedLayout),
          ),
          OnscreenKeyboardPresentation.floating => _buildFloating(
            context,
            resolvedLayout,
          ),
        },
      ),
    );
  }

  Widget _buildFloating(BuildContext context, KeyboardLayout resolvedLayout) {
    return Overlay(
      initialEntries: [
        OverlayEntry(
          builder: (context) => OnscreenKeyboardTheme(
            data: widget.theme ?? const OnscreenKeyboardThemeData(),
            child: Stack(
              children: [
                // the app widget
                OnscreenKeyboardObscuredArea(
                  rect: Rect.zero,
                  child: widget.child,
                ),

                // keyboard
                if (widget.enabled && _visible)
                  Positioned.fill(
                    child: Builder(
                      builder: (context) {
                        final useSaveArea = context.theme.useSafeArea ?? true;
                        return SafeArea(
                          top: useSaveArea,
                          right: useSaveArea,
                          bottom: useSaveArea,
                          left: useSaveArea,
                          child: Builder(
                            builder: (context) {
                              // drag handle keyboard widget
                              final dragHandle = GestureDetector(
                                onPanStart: (_) =>
                                    _draggingListener.value = true,
                                onPanCancel: () =>
                                    _draggingListener.value = false,
                                onPanDown: (_) =>
                                    _draggingListener.value = true,
                                onPanEnd: (_) =>
                                    _draggingListener.value = false,
                                onPanUpdate: (details) {
                                  final keyboardSize =
                                      _keyboardKey.currentContext!.size!;
                                  _alignListener.value = (
                                    (_alignListener.value.$1 +
                                            details.delta.dx /
                                                (context.size!.width -
                                                    keyboardSize.width))
                                        .clamp(0.0, 1.0),
                                    (_alignListener.value.$2 +
                                            details.delta.dy /
                                                (context.size!.height -
                                                    keyboardSize.height))
                                        .clamp(0.0, 1.0),
                                  );
                                },
                                child: ValueListenableBuilder(
                                  valueListenable: _draggingListener,
                                  builder: (context, value, child) {
                                    if (child != null) return child;
                                    return IconButton(
                                      mouseCursor: value
                                          ? SystemMouseCursors.grabbing
                                          : SystemMouseCursors.grab,
                                      onPressed: null,
                                      icon: Icon(
                                        Icons.drag_handle_rounded,
                                        color: Theme.of(
                                          context,
                                        ).iconTheme.color,
                                      ),
                                    );
                                  },
                                  child: widget.dragHandle,
                                ),
                              );

                              final keyboard = _KeyboardTapRegion(
                                child: OnscreenKeyboardTheme(
                                  data:
                                      resolvedLayout.modes[_mode]!.theme?.call(
                                        context,
                                      ) ??
                                      context.theme,
                                  child: Builder(
                                    key: _keyboardKey,
                                    builder: (context) {
                                      final colors = Theme.of(
                                        context,
                                      ).colorScheme;
                                      final theme = context.theme;
                                      final borderRadius =
                                          theme.borderRadius ??
                                          BorderRadius.circular(6);
                                      return Material(
                                        type: MaterialType.transparency,
                                        child: Container(
                                          width: widget.width?.call(context),
                                          margin: theme.margin,
                                          padding: theme.padding,
                                          clipBehavior: Clip.hardEdge,
                                          decoration: BoxDecoration(
                                            color: theme.color,
                                            borderRadius: borderRadius,
                                            gradient: theme.gradient,
                                            boxShadow:
                                                theme.boxShadow ??
                                                [
                                                  BoxShadow(
                                                    color: colors.shadow.fade(
                                                      .05,
                                                    ),
                                                    spreadRadius: 5,
                                                    blurRadius: 5,
                                                  ),
                                                ],
                                          ),
                                          foregroundDecoration: BoxDecoration(
                                            borderRadius: borderRadius,
                                            border:
                                                theme.border ??
                                                Border.all(
                                                  color: colors.outline.fade(),
                                                ),
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              if (widget.showControlBar)
                                                _ControlBar(
                                                  dragHandle: dragHandle,
                                                  actions: widget
                                                      .buildControlBarActions
                                                      ?.call(context),
                                                ),
                                              RawOnscreenKeyboard(
                                                aspectRatio: widget.aspectRatio,
                                                onKeyDown: _onKeyDown,
                                                onKeyUp: _onKeyUp,
                                                onAlternate: _insertText,
                                                onSpaceCursorMove:
                                                    widget
                                                        .editingGestures
                                                        .spaceCursorControl
                                                    ? _moveCursor
                                                    : null,
                                                onDeleteWord:
                                                    widget
                                                        .editingGestures
                                                        .wordDelete
                                                    ? _deletePreviousWord
                                                    : null,
                                                onTapSample: _handleTapSample,
                                                onSwipeData: _swipeEnabled
                                                    ? _handleSwipeData
                                                    : null,
                                                onSwipeDataUpdate: _swipeEnabled
                                                    ? _previewSwipeData
                                                    : null,
                                                feedback: widget.feedback,
                                                layout: resolvedLayout,
                                                mode: _mode,
                                                pressedActionKeys:
                                                    _pressedActionKeys,
                                                showSecondary: _showSecondary,
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              );

                              return AnimatedBuilder(
                                animation: _alignListener,
                                builder: (context, child) => Align(
                                  alignment: Alignment(
                                    _alignListener.value.$1 * 2 - 1,
                                    _alignListener.value.$2 * 2 - 1,
                                  ),
                                  child: child,
                                ),
                                child: keyboard,
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Keeps the app-level overlay available while a phone presentation retargets
/// for runtime configuration, focus, visibility, or animation changes.
class _RetargetableOverlay extends StatefulWidget {
  const _RetargetableOverlay({required this.child});

  final Widget child;

  @override
  State<_RetargetableOverlay> createState() => _RetargetableOverlayState();
}

class _RetargetableOverlayState extends State<_RetargetableOverlay> {
  late final OverlayEntry _entry = OverlayEntry(
    builder: (context) => widget.child,
  );

  @override
  void didUpdateWidget(covariant _RetargetableOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    _entry.markNeedsBuild();
  }

  @override
  Widget build(BuildContext context) => Overlay(initialEntries: [_entry]);
}

/// Default control bar widget used in the on-screen keyboard.
///
/// This bar typically appears at the top of the keyboard and provides:
class _ControlBar extends StatelessWidget {
  /// Creates a control bar for the on-screen keyboard.
  const _ControlBar({required this.dragHandle, this.actions});

  /// A widget used for dragging the keyboard.
  final Widget dragHandle;

  /// {@template controlBar.actions}
  /// Optional custom action widgets shown on the right side of the control bar.
  ///
  /// If not provided or is empty, default actions are shown:
  /// - Move to bottom
  /// - Move to top
  /// - Close keyboard
  /// {@endtemplate}
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final theme = context.theme;

    final Widget trailing;
    if (actions != null && actions!.isNotEmpty) {
      trailing = Row(mainAxisSize: MainAxisSize.min, children: actions!);
    } else {
      trailing = Flexible(
        child: FittedBox(
          child: Row(
            children: [
              IconButton(
                onPressed: () {
                  OnscreenKeyboard.of(context).moveToBottom();
                },
                icon: const Icon(Icons.arrow_downward_rounded),
                tooltip: 'Move to bottom',
              ),
              IconButton(
                onPressed: () {
                  OnscreenKeyboard.of(context).moveToTop();
                },
                icon: const Icon(Icons.arrow_upward_rounded),
                tooltip: 'Move to top',
              ),
              IconButton(
                onPressed: () {
                  OnscreenKeyboard.of(context).close();
                },
                icon: const Icon(Icons.close_rounded),
                tooltip: 'Close',
              ),
            ],
          ),
        ),
      );
    }

    return Material(
      color: theme.controlBarColor ?? colors.surfaceContainer,
      child: IconButtonTheme(
        data: IconButtonThemeData(style: IconButton.styleFrom(iconSize: 16)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [dragHandle, trailing],
        ),
      ),
    );
  }
}

/// An [InheritedWidget] that provides [OnscreenKeyboardController]
/// to its descendants.
class _OnscreenKeyboardProvider extends InheritedWidget {
  const _OnscreenKeyboardProvider({required this.state, required super.child});

  /// The state of the nearest [OnscreenKeyboard] in the widget tree.
  final _OnscreenKeyboardState state;

  @override
  bool updateShouldNotify(_OnscreenKeyboardProvider oldWidget) =>
      oldWidget.state != state;
}

/// The keyboard's tap regions: a tap on a key keeps the focused field
/// focused ([TextFieldTapRegion]) and counts as inside every pop-up that holds
/// the field ([FocusedFieldTapRegion]), so typing never closes that pop-up.
class _KeyboardTapRegion extends StatelessWidget {
  const _KeyboardTapRegion({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      TextFieldTapRegion(child: FocusedFieldTapRegion(child: child));
}
