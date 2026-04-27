import 'dart:async';
import 'dart:convert';
import 'dart:isolate';

import 'package:syntax_tree/evaluation_result.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:math_core/math_core.dart';
import 'package:math_keyboard/math_keyboard.dart';
import 'package:syntax_tree/syntax_tree.dart';
// ignore: implementation_imports
import 'package:math_keyboard/src/foundation/node.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/custom_tex_parser.dart';
import '../models/function_button_data.dart';
import '../models/history_entry.dart';
import '../widgets/calculator_app_bar.dart';
import '../widgets/calculator_display.dart';
import '../widgets/calculator_function_pad.dart';
import '../widgets/calculator_history_panel.dart';

/// Main calculator screen containing the expression field, result bar,
/// history panel, function pad, and app menu.
class CalculatorPage extends StatefulWidget {
  /// Creates the main calculator page.
  const CalculatorPage({super.key, required this.title});

  /// Title displayed in the app bar and dialog metadata.
  final String title;

  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

/// State for [CalculatorPage].
///
/// Manages text insertion into the expression field and interactive controls
/// used by the calculator UI.
class _CalculatorPageState extends State<CalculatorPage> {
  static const double _splitLayoutWidth = 980;
  static const String _brandLogoAsset = 'assets/logo/logo512.png';
  static const String _brandCatAsset = 'assets/logocat/logocat512.png';
  static const String _brandTitleAsset = 'assets/title/title500.png';
  static const String _historyStorageKey = 'calculator.history';
  static const String _resultStorageKey = 'calculator.result';
  static const String _compactViewStorageKey = 'calculator.compact_view';
  static const int _maxHistoryItems = 50;
  static const Duration _previewDebounce = Duration(milliseconds: 200);
  final MathFieldEditingController _expressionController =
      MathFieldEditingController();
  final FocusNode _expressionFocusNode = FocusNode();
  _CompactPanelView _compactPanelView = _CompactPanelView.keypad;
  String _resultText = '';
  String? _expressionErrorText;
  bool _isCalculating = false;
  Timer? _previewDebounceTimer;

  final List<HistoryEntry> _historyItems = [];

  static const List<List<FunctionButtonData>> _functionRows = [
    [
      FunctionButtonData(label: '!', insertion: '!'),
      FunctionButtonData(
        label: 'π',
        insertion:
            '{'
            r'\pi'
            '}',
      ),
      FunctionButtonData(label: 'e', insertion: '{e}'),
      FunctionButtonData(label: 'logᵧ(x)', insertion: r'\log_'),
      FunctionButtonData(label: 'ln(x)', insertion: r'\ln'),
    ],
    [
      FunctionButtonData(label: 'x²', insertion: '__POWER_TWO__'),
      FunctionButtonData(label: 'xʸ', insertion: '^'),
      FunctionButtonData(label: '×10ˣ', insertion: r'\cdot 10^'),
      FunctionButtonData(label: '√x', insertion: r'\sqrt{'),
      FunctionButtonData(label: 'ʸ√x', insertion: r'\nrt_'),
    ],
    [
      FunctionButtonData(label: '7', insertion: '7', isNumber: true),
      FunctionButtonData(label: '8', insertion: '8', isNumber: true),
      FunctionButtonData(label: '9', insertion: '9', isNumber: true),
      FunctionButtonData(label: '(', insertion: '('),
      FunctionButtonData(label: ')', insertion: ')'),
    ],
    [
      FunctionButtonData(label: '4', insertion: '4', isNumber: true),
      FunctionButtonData(label: '5', insertion: '5', isNumber: true),
      FunctionButtonData(label: '6', insertion: '6', isNumber: true),
      FunctionButtonData(label: '×', insertion: r'\cdot'),
      FunctionButtonData(label: '÷', insertion: r'\frac'),
    ],
    [
      FunctionButtonData(label: '1', insertion: '1', isNumber: true),
      FunctionButtonData(label: '2', insertion: '2', isNumber: true),
      FunctionButtonData(label: '3', insertion: '3', isNumber: true),
      FunctionButtonData(label: '+', insertion: '+'),
      FunctionButtonData(label: '-', insertion: '-'),
    ],
    [
      FunctionButtonData(label: '0', insertion: '0', isNumber: true),
      FunctionButtonData(label: '.', insertion: '.', isNumber: true),
      FunctionButtonData(label: '%', insertion: r'\%'),
      FunctionButtonData(label: '←', insertion: '__LEFT__'),
      FunctionButtonData(label: '→', insertion: '__RIGHT__'),
    ],
  ];

  /// Releases controller and focus resources used by the expression field.
  @override
  void initState() {
    super.initState();
    _loadPersistedState();
    _expressionController.addListener(() {
      final String tex = _expressionController.currentEditingValue(
        placeholderWhenEmpty: false,
      );
      _previewDebounceTimer?.cancel();
      _previewDebounceTimer = Timer(_previewDebounce, () {
        if (!mounted) {
          return;
        }
        if (tex.trim().isEmpty) {
          setState(() {
            _expressionErrorText = null;
            _resultText = '';
          });
          _saveResult();
        } else {
          _calculateExpression();
        }
      });
    });
  }

  @override
  void dispose() {
    _previewDebounceTimer?.cancel();
    _expressionController.dispose();
    _expressionFocusNode.dispose();
    super.dispose();
  }

  /// Inserts [text] into the expression field using the MathField controller.
  void _insertText(String text) {
    if (text == '__LEFT__') {
      _expressionController.goBack();
    } else if (text == '__RIGHT__') {
      _expressionController.goNext();
    } else if (text == r'\sqrt{') {
      _expressionController.addFunction(r'\sqrt', [TeXArg.braces]);
    } else if (text == r'\nrt_') {
      _expressionController.addFunction(r'\sqrt', [
        TeXArg.brackets,
        TeXArg.braces,
      ]);
    } else if (text == r'\frac') {
      _expressionController.addFunction(r'\frac', [
        TeXArg.braces,
        TeXArg.braces,
      ]);
    } else if (text == '__POWER_TWO__') {
      _expressionController.addFunction('^', [TeXArg.braces]);
      _expressionController.addLeaf('2');
      _expressionController.goNext();
    } else if (text == '^') {
      _expressionController.addFunction('^', [TeXArg.braces]);
    } else if (text == r'\log_') {
      _expressionController.addFunction(r'\log_', [
        TeXArg.braces,
        TeXArg.parentheses,
      ]);
    } else if (const [
      r'\sin',
      r'\cos',
      r'\tan',
      r'\ln',
      r'\sin^{-1}',
      r'\cos^{-1}',
      r'\tan^{-1}',
    ].contains(text)) {
      _expressionController.addFunction(text, [TeXArg.parentheses]);
    } else {
      _expressionController.addLeaf(text);
    }
  }

  /// Removes the character immediately before the caret.
  void _backspace() {
    _expressionController.goBack(deleteMode: true);
  }

  /// Clears the entire expression field and returns focus to it.
  void _clearExpression() {
    _expressionController.clear();
    _expressionFocusNode.requestFocus();
  }

  SyntaxTree tree = SyntaxTree();
  int _currentPrecision = 10;
  bool _showAsDecimal = false;

  /// Evaluates the expression and stores it as a history item.
  Future<void> _calculateExpression({
    bool reuseTree = false,
    bool isToggle = false,
    bool saveToHistory = false,
    int precisionIncrement = 10,
  }) async {
    if (!reuseTree) {
      setState(() {
        _isCalculating = true;
      });
    }

    final String tex = _expressionController.currentEditingValue(
      placeholderWhenEmpty: false,
    );

    if (!reuseTree) {
      _currentPrecision = 10;
      _showAsDecimal = false;
      debugPrint('Calculating expression: $tex');
      if (tex.trim().isEmpty) {
        setState(() {
          _expressionErrorText = 'Enter an expression.';
          _isCalculating = false;
        });
        return;
      }

      try {
        final parsedExpression = CustomTeXParser(tex).parse();
        debugPrint('Parsed expression: $parsedExpression');

        tree.clear();
        tree.parseEquation(parsedExpression.toString());
        tree.printTree();
      } catch (e) {
        debugPrint('Error parsing expression: $e');
        setState(() {
          _resultText = 'Error';
          _expressionErrorText = 'Invalid expression. Please check syntax.';
          _isCalculating = false;
        });
        _saveResult();
        return;
      }
    } else if (!isToggle) {
      _currentPrecision += precisionIncrement;
    }

    try {
      final String formattedResult;

      final result = await _runEvaluateIsolate(
        tree,
        _currentPrecision,
        _showAsDecimal,
      );

      tree = result.$1;
      formattedResult = result.$2;

      setState(() {
        _resultText = formattedResult;
        _expressionErrorText = null;
        if (!reuseTree) {
          _currentPrecision = 10;
          if (saveToHistory) {
            _appendHistoryEntry(tex, formattedResult);
          }
        }
      });
      _saveState();
    } catch (e) {
      debugPrint('Error evaluating expression: $e');
      setState(() {
        _resultText = 'Error';
        _expressionErrorText = 'Evaluation error.';
      });
      _saveResult();
    } finally {
      if (mounted && !reuseTree) {
        setState(() {
          _isCalculating = false;
        });
      }
    }
  }

  /// Clears all history entries.
  void _clearHistory() {
    setState(_historyItems.clear);
    _saveHistory();
  }

  void _deleteHistoryEntry(HistoryEntry entry) {
    setState(() {
      _historyItems.remove(entry);
    });
    _saveHistory();
  }

  /// Restores a history entry expression into the editor.
  void _reuseHistoryEntry(HistoryEntry entry) {
    try {
      final parsedExpression = CustomTeXParser(entry.expression).parse();
      _expressionController.updateValue(parsedExpression);
    } catch (_) {
      _clearExpression();
      _expressionController.addLeaf(entry.expression);
    }
    _expressionFocusNode.requestFocus();
  }

  bool _appendHistoryEntry(String expression, String result) {
    if (_historyItems.isNotEmpty &&
        _historyItems.first.expression == expression &&
        _historyItems.first.result == result) {
      return false;
    }

    _historyItems.insert(
      0,
      HistoryEntry(expression: expression, result: result),
    );
    if (_historyItems.length > _maxHistoryItems) {
      _historyItems.removeRange(_maxHistoryItems, _historyItems.length);
    }
    return true;
  }

  Future<void> _loadPersistedState() async {
    final prefs = await SharedPreferences.getInstance();
    final rawJson = prefs.getString(_historyStorageKey);
    final persistedResult = prefs.getString(_resultStorageKey);
    final persistedCompactView = prefs.getString(_compactViewStorageKey);
    try {
      var loadedEntries = <HistoryEntry>[];
      if (rawJson != null && rawJson.isNotEmpty) {
        final decoded = jsonDecode(rawJson);
        if (decoded is List) {
          loadedEntries = decoded
              .whereType<Map<String, dynamic>>()
              .map(HistoryEntry.fromMap)
              .where((entry) => entry.expression.trim().isNotEmpty)
              .take(_maxHistoryItems)
              .toList();
        }
      }

      if (!mounted) {
        return;
      }

      setState(() {
        if (loadedEntries.isNotEmpty) {
          _historyItems
            ..clear()
            ..addAll(loadedEntries);
        }
        if (persistedResult != null && persistedResult.isNotEmpty) {
          _resultText = persistedResult;
        }
        if (persistedCompactView == _CompactPanelView.history.name) {
          _compactPanelView = _CompactPanelView.history;
        }
      });

      _expressionController.clear();
    } catch (e) {
      // Ignore malformed persisted history and keep current in-memory defaults.
    }
  }

  Future<void> _saveState() async {
    await Future.wait([_saveHistory(), _saveResult()]);
  }

  Future<void> _saveHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      _historyItems.map((item) => item.toMap()).toList(),
    );
    await prefs.setString(_historyStorageKey, encoded);
  }

  Future<void> _saveResult() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_resultStorageKey, _resultText);
  }

  Future<void> _saveCompactView() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_compactViewStorageKey, _compactPanelView.name);
  }

  /// Opens the standard Flutter about dialog for the application.
  void _showAboutDialog() {
    showAboutDialog(
      context: context,
      applicationName: widget.title,
      applicationVersion: '1.0.0',
      applicationIcon: Image.asset(_brandLogoAsset, width: 48, height: 48),
      children: [
        const Text('Scientific calculator for the IVS Projekt 2 team project.'),
        const SizedBox(height: 8),
        Center(
          child: Image.asset(_brandCatAsset, width: 120, fit: BoxFit.contain),
        ),
      ],
    );
  }

  /// Builds the calculator UI layout.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CalculatorAppBar(
        title: widget.title,
        titleAssetPath: _brandTitleAsset,
        logoAssetPath: _brandLogoAsset,
        onAboutSelected: _showAboutDialog,
      ),
      body: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.enter): () =>
              _calculateExpression(saveToHistory: true),
          const SingleActivator(LogicalKeyboardKey.numpadEnter): () =>
              _calculateExpression(saveToHistory: true),
        },
        child: Focus(
          autofocus: true,
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final bool useSplitLayout =
                    constraints.maxWidth >= _splitLayoutWidth;
                final double expressionHeight = (constraints.maxHeight * 0.22)
                    .clamp(120.0, 180.0);
                const double resultHeight = 96.0;

                return Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    children: [
                      SizedBox(
                        height: expressionHeight + resultHeight + 10,
                        child: CalculatorDisplay(
                          controller: _expressionController,
                          focusNode: _expressionFocusNode,
                          onSubmitRequested: () =>
                              _calculateExpression(saveToHistory: true),
                          errorText: _expressionErrorText,
                          resultText: _resultText,
                          isCalculating: _isCalculating,
                          onIncreasePrecisionRequested:
                              (tree.root?.value is RationalResult &&
                                  !_showAsDecimal)
                              ? null
                              : () => _calculateExpression(reuseTree: true),
                          onAutoIncreasePrecisionRequested:
                              (tree.root?.value is RationalResult &&
                                  !_showAsDecimal)
                              ? null
                              : () => _calculateExpression(
                                  reuseTree: true,
                                  precisionIncrement: 50,
                                ),
                          onToggleFractionRequested:
                              (tree.root?.value is RationalResult)
                              ? () {
                                  setState(() {
                                    _showAsDecimal = !_showAsDecimal;
                                  });
                                  if (tree.root != null) {
                                    _calculateExpression(
                                      reuseTree: true,
                                      isToggle: true,
                                    );
                                  }
                                }
                              : null,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: useSplitLayout
                            ? _buildSplitContent()
                            : _buildCompactContent(),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSplitContent() {
    return Row(
      children: [
        Expanded(
          child: CalculatorHistoryPanel(
            historyItems: _historyItems,
            onClearHistory: _clearHistory,
            onReuseEntry: _reuseHistoryEntry,
            onDeleteEntry: _deleteHistoryEntry,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: _buildFunctionPad()),
      ],
    );
  }

  Widget _buildCompactContent() {
    final isKeypad = _compactPanelView == _CompactPanelView.keypad;
    final theme = Theme.of(context);

    final segmentButton = Container(
      height: 40,
      width: 220,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOutCubic,
            alignment: isKeypad ? Alignment.centerLeft : Alignment.centerRight,
            child: Container(
              width: 110,
              height: 40,
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _buildToggleTab(
                  title: 'Keypad',
                  icon: Icons.dialpad_outlined,
                  value: _CompactPanelView.keypad,
                ),
              ),
              Expanded(
                child: _buildToggleTab(
                  title: 'History',
                  icon: Icons.history,
                  value: _CompactPanelView.history,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final dummyAction = const SizedBox(width: 220, height: 40);

    return Stack(
      children: [
        Column(
          children: [
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: _compactPanelView == _CompactPanelView.keypad
                    ? KeyedSubtree(
                        key: const ValueKey<String>('keypad'),
                        child: _buildFunctionPad(headerAction: dummyAction),
                      )
                    : KeyedSubtree(
                        key: const ValueKey<String>('history'),
                        child: CalculatorHistoryPanel(
                          headerAction: dummyAction,
                          historyItems: _historyItems,
                          onClearHistory: _clearHistory,
                          onReuseEntry: _reuseHistoryEntry,
                          onDeleteEntry: _deleteHistoryEntry,
                        ),
                      ),
              ),
            ),
          ],
        ),
        Positioned(left: 24, top: 24, child: segmentButton),
      ],
    );
  }

  Widget _buildToggleTab({
    required String title,
    required IconData icon,
    required _CompactPanelView value,
  }) {
    final isSelected = _compactPanelView == value;
    final theme = Theme.of(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (!isSelected) {
          setState(() {
            _compactPanelView = value;
          });
          _saveCompactView();
        }
      },
      child: SizedBox(
        height: 40,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected
                  ? theme.colorScheme.onPrimary
                  : theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 250),
              style: TextStyle(
                color: isSelected
                    ? theme.colorScheme.onPrimary
                    : theme.colorScheme.onSurfaceVariant,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              child: Text(title),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFunctionPad({Widget? headerAction}) {
    return CalculatorFunctionPad(
      headerAction: headerAction,
      functionRows: _functionRows,
      onDeletePressed: _backspace,
      onClearPressed: _clearExpression,
      onFractionPressed: () {
        _expressionController.addFunction(r'\frac', [
          TeXArg.braces,
          TeXArg.braces,
        ]);
      },
      onFunctionPressed: _insertText,
    );
  }
}

Future<(SyntaxTree, String)> _runEvaluateIsolate(
  SyntaxTree tree,
  int precision,
  bool showAsDecimal,
) {
  return Isolate.run(() {
    MathCore.evaluate(tree, precision);

    final value = tree.root?.value;
    final String formattedResult;

    if (value == null) {
      throw FormatException('Evaluation did not produce a result.');
    } else if (value is RationalResult && showAsDecimal) {
      formattedResult = value.decimalValue;
    } else {
      formattedResult = value.toString();
    }

    return (tree, formattedResult);
  });
}

enum _CompactPanelView { keypad, history }
