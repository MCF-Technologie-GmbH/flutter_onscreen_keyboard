// ignore_for_file: public_member_api_docs

import 'package:flutter/material.dart';
import 'package:flutter_onscreen_keyboard/src/constants/action_key_type.dart';
import 'package:flutter_onscreen_keyboard/src/models/keys.dart';
import 'package:flutter_onscreen_keyboard/src/models/layout.dart';
import 'package:flutter_onscreen_keyboard/src/phone/typing.dart';
import 'package:flutter_onscreen_keyboard/src/utils/extensions.dart';

/// A compact, field-aware English/German phone keyboard.
class PhoneKeyboardLayout extends KeyboardLayout {
  const PhoneKeyboardLayout({
    this.locale = const Locale('en'),
    this.fieldConfiguration,
  });

  final Locale locale;
  final OnscreenKeyboardFieldConfiguration? fieldConfiguration;

  bool get _german => locale.languageCode.toLowerCase() == 'de';

  @override
  double get aspectRatio => 2.75;

  @override
  Map<String, KeyboardMode> get modes {
    final kind = fieldConfiguration?.inputKind;
    if (kind == OnscreenKeyboardInputKind.number ||
        kind == OnscreenKeyboardInputKind.signedDecimal) {
      return {
        'numbers': KeyboardMode(
          rows: _numberRows(
            signed: kind == OnscreenKeyboardInputKind.signedDecimal,
          ),
        ),
      };
    }
    if (kind == OnscreenKeyboardInputKind.phone) {
      return {'phone': KeyboardMode(rows: _phoneRows)};
    }
    return {
      'letters': KeyboardMode(rows: _letterRows),
      'symbols': KeyboardMode(rows: _symbolRows),
      'symbolsMore': KeyboardMode(rows: _moreSymbolRows),
    };
  }

  List<KeyboardRow> get _letterRows {
    final first = _german ? 'qwertzuiop' : 'qwertyuiop';
    final third = _german ? 'yxcvbnm' : 'zxcvbnm';
    return [
      KeyboardRow(
        keys: [
          ...first.split('').map(_letter),
        ],
      ),
      KeyboardRow(
        leading: const Expanded(flex: 10, child: SizedBox.shrink()),
        keys: 'asdfghjkl'.split('').map(_letter).toList(),
        trailing: const Expanded(flex: 10, child: SizedBox.shrink()),
      ),
      KeyboardRow(
        keys: [
          const OnscreenKeyboardKey.action(
            name: ActionKeyType.shift,
            child: Icon(Icons.arrow_upward_rounded),
            flex: 56,
            canHold: true,
          ),
          ...third.split('').map((key) => _letter(key, flex: 40)),
          _backspace,
        ],
      ),
      KeyboardRow(
        keys: [
          OnscreenKeyboardKey.action(
            name: ActionKeyType.modeSwitch,
            label: '?123',
            onTap: (context) => context.controller.setModeNamed('symbols'),
            flex: 30,
          ),
          OnscreenKeyboardKey.action(
            name: ActionKeyType.language,
            label: _german ? 'DE' : 'EN',
            flex: 26,
          ),
          ..._contextKeys,
          OnscreenKeyboardKey.action(
            name: ActionKeyType.enter,
            label: _enterLabel(fieldConfiguration?.inputAction),
            child: Icon(_enterIcon(fieldConfiguration?.inputAction)),
            flex: 34,
          ),
        ],
      ),
    ];
  }

  List<OnscreenKeyboardKey> get _contextKeys =>
      switch (fieldConfiguration?.inputKind) {
        OnscreenKeyboardInputKind.email => [
          _plain('@', flex: 24),
          const OnscreenKeyboardKey.text(
            primary: ' ',
            child: Icon(Icons.space_bar_rounded),
            flex: 72,
          ),
          _plain('.'),
        ],
        OnscreenKeyboardInputKind.url => const [
          OnscreenKeyboardKey.text(primary: '/', flex: 22),
          OnscreenKeyboardKey.text(primary: ':', flex: 18),
          OnscreenKeyboardKey.text(primary: '.com', flex: 52),
        ],
        _ => [
          _plain(',', flex: 18),
          const OnscreenKeyboardKey.text(
            primary: ' ',
            child: Icon(Icons.space_bar_rounded),
            flex: 92,
          ),
          _plain('.', flex: 18),
        ],
      };

  // Both third rows total 392 flex units: seven letters at 40 or eight
  // symbols at 35, between two actions at 56. Backspace stays fixed.
  static const _backspace = OnscreenKeyboardKey.action(
    name: ActionKeyType.backspace,
    child: Icon(Icons.backspace_outlined),
    flex: 56,
    repeatable: true,
  );

  List<KeyboardRow> get _symbolRows => _symbols(
    first: '1234567890',
    second: _german ? '@#€%&-+()' : r'@#$%&-+()',
    third: const ['*', '/', '"', "'", ':', ';', '!', '?'],
    pageLabel: r'=\<',
    pageMode: 'symbolsMore',
  );

  List<KeyboardRow> get _moreSymbolRows => _symbols(
    first: '~`|•√π÷×§°',
    second: r'£¥$¢^_={}\',
    third: const ['[', ']', '<', '>', '©', '®', '™', '±'],
    pageLabel: '?123',
    pageMode: 'symbols',
  );

  List<KeyboardRow> _symbols({
    required String first,
    required String second,
    required List<String> third,
    required String pageLabel,
    required String pageMode,
  }) => [
    _row(first),
    _row(second),
    KeyboardRow(
      keys: [
        OnscreenKeyboardKey.action(
          name: ActionKeyType.modeSwitch,
          label: pageLabel,
          onTap: (context) => context.controller.setModeNamed(pageMode),
          flex: 56,
        ),
        ...third.map((key) => _plain(key, flex: 35)),
        _backspace,
      ],
    ),
    KeyboardRow(
      keys: [
        OnscreenKeyboardKey.action(
          name: ActionKeyType.modeSwitch,
          label: 'ABC',
          onTap: (context) => context.controller.setModeNamed('letters'),
          flex: 34,
        ),
        _plain(',', flex: 18),
        const OnscreenKeyboardKey.text(
          primary: ' ',
          child: Icon(Icons.space_bar_rounded),
          flex: 100,
        ),
        _plain('.', flex: 18),
        OnscreenKeyboardKey.action(
          name: ActionKeyType.enter,
          label: _enterLabel(fieldConfiguration?.inputAction),
          child: Icon(_enterIcon(fieldConfiguration?.inputAction)),
          flex: 34,
        ),
      ],
    ),
  ];

  List<KeyboardRow> _numberRows({required bool signed}) => [
    _row('123'),
    _row('456'),
    _row('789'),
    if (signed) ...[
      KeyboardRow(
        keys: [
          const OnscreenKeyboardKey.text(primary: '-'),
          OnscreenKeyboardKey.text(
            primary: '0',
            alternates: (fieldConfiguration?.offersInfinity ?? false)
                ? const ['0', onscreenKeyboardInfinity]
                : const [],
          ),
          OnscreenKeyboardKey.text(
            primary: fieldConfiguration?.decimalSeparator ?? '.',
          ),
        ],
      ),
      KeyboardRow(
        keys: [
          const OnscreenKeyboardKey.action(
            name: ActionKeyType.backspace,
            child: Icon(Icons.backspace_outlined),
            repeatable: true,
          ),
          OnscreenKeyboardKey.action(
            name: ActionKeyType.enter,
            label: _enterLabel(fieldConfiguration?.inputAction),
            child: Icon(_enterIcon(fieldConfiguration?.inputAction)),
          ),
        ],
      ),
    ] else
      KeyboardRow(
        keys: [
          const OnscreenKeyboardKey.action(
            name: ActionKeyType.backspace,
            child: Icon(Icons.backspace_outlined),
            repeatable: true,
          ),
          const OnscreenKeyboardKey.text(primary: '0'),
          OnscreenKeyboardKey.action(
            name: ActionKeyType.enter,
            label: _enterLabel(fieldConfiguration?.inputAction),
            child: Icon(_enterIcon(fieldConfiguration?.inputAction)),
          ),
        ],
      ),
  ];

  List<KeyboardRow> get _phoneRows => [
    _row('123'),
    _row('456'),
    _row('789'),
    const KeyboardRow(
      keys: [
        OnscreenKeyboardKey.text(primary: '+'),
        OnscreenKeyboardKey.text(primary: '0'),
        OnscreenKeyboardKey.text(primary: '#'),
        OnscreenKeyboardKey.action(
          name: ActionKeyType.backspace,
          child: Icon(Icons.backspace_outlined),
          repeatable: true,
        ),
        OnscreenKeyboardKey.action(
          name: ActionKeyType.enter,
          child: Icon(Icons.done_rounded),
        ),
      ],
    ),
  ];

  KeyboardRow _row(String keys) =>
      KeyboardRow(keys: keys.split('').map(_plain).toList());

  OnscreenKeyboardKey _plain(String key, {int flex = 20}) {
    final alternates = _symbolAlternates[key];
    return OnscreenKeyboardKey.text(
      primary: key,
      flex: flex,
      alternates: alternates == null ? const [] : [key, ...alternates],
    );
  }

  static const _symbolAlternates = <String, List<String>>{
    '.': [',', '?', '!', ':', ';', '…'],
    ',': [';', ':'],
    '-': ['–', '—', '_'],
    "'": ['‘', '’'],
    '"': ['“', '”', '„', '«', '»'],
    r'$': ['€', '£', '¥', '¢'],
    '€': [r'$', '£', '¥', '¢'],
    '£': ['€', r'$', '¥', '¢'],
    '%': ['‰'],
    '=': ['≠', '≈'],
    '<': ['≤', '‹', '«'],
    '>': ['≥', '›', '»'],
    '1': ['¹', '½', '⅓', '¼'],
    '2': ['²', '⅔'],
    '3': ['³', '¾'],
    '0': ['⁰', '°'],
  };

  OnscreenKeyboardKey _letter(String key, {int flex = 20}) {
    final alternates = _alternates[key];
    return OnscreenKeyboardKey.text(
      primary: key,
      flex: flex,
      alternates: alternates == null ? const [] : [key, ...alternates],
    );
  }

  Map<String, List<String>> get _alternates => {
    'a': const ['á', 'à', 'â', 'ä', 'ã', 'å', 'æ'],
    'c': const ['ç', 'č'],
    'd': const ['ď', 'ð'],
    'e': const ['é', 'è', 'ê', 'ë'],
    'g': const ['ğ'],
    'i': const ['í', 'ì', 'î', 'ï'],
    'l': const ['ł'],
    'n': const ['ñ'],
    'o': const ['ó', 'ò', 'ô', 'ö', 'õ', 'ø', 'œ'],
    's': const ['ß', 'š'],
    't': const ['ť', 'ţ', 'þ'],
    'u': const ['ú', 'ù', 'û', 'ü'],
    'y': const ['ý', 'ÿ'],
    'z': const ['ž'],
  };

  static IconData _enterIcon(TextInputAction? action) => switch (action) {
    TextInputAction.next => Icons.navigate_next_rounded,
    TextInputAction.go => Icons.arrow_forward_rounded,
    TextInputAction.search => Icons.search_rounded,
    TextInputAction.send => Icons.send_rounded,
    TextInputAction.newline => Icons.keyboard_return_rounded,
    _ => Icons.done_rounded,
  };

  static String _enterLabel(TextInputAction? action) => switch (action) {
    TextInputAction.next => 'Next',
    TextInputAction.go => 'Go',
    TextInputAction.search => 'Search',
    TextInputAction.send => 'Send',
    TextInputAction.newline => 'Return',
    _ => 'Done',
  };
}
