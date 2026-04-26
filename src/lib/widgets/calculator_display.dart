import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:math_keyboard/math_keyboard.dart';

class CalculatorDisplay extends StatefulWidget {
  const CalculatorDisplay({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onSubmitRequested,
    required this.resultText,
    this.onIncreasePrecisionRequested,
    this.onAutoIncreasePrecisionRequested,
    this.onToggleFractionRequested,
    this.errorText,
    this.helperText,
    this.isCalculating = false,
  });

  final MathFieldEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSubmitRequested;
  final VoidCallback? onIncreasePrecisionRequested;
  final VoidCallback? onAutoIncreasePrecisionRequested;
  final VoidCallback? onToggleFractionRequested;
  final String resultText;
  final String? errorText;
  final String? helperText;
  final bool isCalculating;

  @override
  State<CalculatorDisplay> createState() => _CalculatorDisplayState();
}

class _CalculatorDisplayState extends State<CalculatorDisplay> {
  static const Duration _containerAnimationDuration = Duration(
    milliseconds: 260,
  );
  static const Duration _contentAnimationDuration = Duration(milliseconds: 320);
  static const Duration _resultAnimationDuration = Duration(milliseconds: 280);
  static const Curve _emphasizedCurve = Curves.easeOutCubic;
  static const Curve _deceleratedCurve = Curves.easeOutQuart;
  static const double _resultPanelHeight = 112;
  static const int _precisionPrefetchDigits = 48;

  late final ScrollController _scrollController = ScrollController();
  late final ScrollController _resultScrollController = ScrollController()
    ..addListener(_handleResultScroll);

  bool _showLeftOverflowIndicator = false;
  bool _preserveResultScrollOnUpdate = false;
  double? _pendingResultOffset;
  double? _resultTargetOffset;
  bool _isPrefetchingPrecision = false;
  bool _hasExpression = false;
  bool _isFocused = false;

  double _resultHorizontalDragRemainder = 0;
  double _resultVerticalDragRemainder = 0;
  Timer? _resultSnapDebounce;

  Timer? _spinnerTimer;
  bool _showSpinner = false;

  bool get _hasResult => widget.resultText.trim().isNotEmpty;
  bool get _showAnimatedEmptyState => !_hasExpression && !_isFocused;
  String get _effectiveResult =>
      widget.resultText.isEmpty ? '0' : widget.resultText;

  @override
  void initState() {
    super.initState();
    _syncLocalInteractionState();

    widget.controller.addListener(_handleExpressionChanged);
    widget.focusNode.addListener(_handleFocusChanged);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _jumpResultToTrailingEdge();
      _handleResultScroll();
    });
  }

  @override
  void didUpdateWidget(covariant CalculatorDisplay oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.isCalculating != oldWidget.isCalculating) {
      if (widget.isCalculating) {
        _spinnerTimer?.cancel();
        _spinnerTimer = Timer(const Duration(milliseconds: 300), () {
          if (mounted && widget.isCalculating) {
            setState(() {
              _showSpinner = true;
            });
          }
        });
      } else {
        _spinnerTimer?.cancel();
        setState(() {
          _showSpinner = false;
        });
      }
    }

    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleExpressionChanged);
      widget.controller.addListener(_handleExpressionChanged);
      _handleExpressionChanged();
    }

    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_handleFocusChanged);
      widget.focusNode.addListener(_handleFocusChanged);
      _handleFocusChanged();
    }

    if (oldWidget.resultText != widget.resultText) {
      double? preservedTargetOffset;

      if (_preserveResultScrollOnUpdate &&
          mounted &&
          _resultScrollController.hasClients) {
        final double step = _resultCharacterStep(context);
        final int addedCharacters =
            widget.resultText.length - oldWidget.resultText.length;
        final double baseOffset =
            _pendingResultOffset ??
            _resultTargetOffset ??
            _resultScrollController.offset;
        final double precisionCompensationOffset =
            math.max(0, addedCharacters) * step;
        final double estimatedMaxScrollExtent =
            _resultScrollController.position.maxScrollExtent +
            precisionCompensationOffset;

        preservedTargetOffset = _snapResultOffset(
          baseOffset + precisionCompensationOffset,
        ).clamp(0.0, estimatedMaxScrollExtent);

        _resultTargetOffset = preservedTargetOffset;
        _resultScrollController.position.correctPixels(preservedTargetOffset);
      }

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_resultScrollController.hasClients) {
          return;
        }

        if (_preserveResultScrollOnUpdate) {
          final double targetOffset = (preservedTargetOffset ?? 0).clamp(
            0.0,
            _resultScrollController.position.maxScrollExtent,
          );

          _scrollResultTo(_snapResultOffset(targetOffset));

          _preserveResultScrollOnUpdate = false;
          _pendingResultOffset = null;
          _isPrefetchingPrecision = false;
        } else {
          _jumpResultToTrailingEdge();
        }

        _handleResultScroll();
      });
    }
  }

  String _currentExpressionText() {
    return widget.controller.currentEditingValue(placeholderWhenEmpty: false);
  }

  void _syncLocalInteractionState() {
    _hasExpression = _currentExpressionText().trim().isNotEmpty;
    _isFocused = widget.focusNode.hasFocus;
  }

  void _handleExpressionChanged() {
    _preserveResultScrollOnUpdate = false;
    _pendingResultOffset = null;
    _resultTargetOffset = null;
    _isPrefetchingPrecision = false;

    final bool nextHasExpression = _currentExpressionText().trim().isNotEmpty;
    if (nextHasExpression != _hasExpression && mounted) {
      setState(() {
        _hasExpression = nextHasExpression;
      });
    }
  }

  void _handleFocusChanged() {
    final bool nextFocused = widget.focusNode.hasFocus;
    if (nextFocused != _isFocused && mounted) {
      setState(() {
        _isFocused = nextFocused;
      });
    }
  }

  void _jumpResultToTrailingEdge() {
    if (!_resultScrollController.hasClients) {
      return;
    }
    _resultTargetOffset = 0;
    _resultScrollController.jumpTo(0);
  }

  void _handleResultScroll() {
    if (!_resultScrollController.hasClients) {
      return;
    }

    final position = _resultScrollController.position;
    final bool shouldShowLeftOverflowIndicator =
        position.maxScrollExtent > 0 &&
        _resultScrollController.offset < position.maxScrollExtent - 1;

    if (shouldShowLeftOverflowIndicator != _showLeftOverflowIndicator) {
      setState(() {
        _showLeftOverflowIndicator = shouldShowLeftOverflowIndicator;
      });
    }
  }

  TextStyle _resultTextStyle(BuildContext context) {
    return GoogleFonts.cascadiaMono(
      textStyle:
          Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold) ??
          const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
    );
  }

  double _resultCharacterStep(BuildContext context) {
    final TextStyle style = _resultTextStyle(context);

    final TextPainter painter = TextPainter(
      text: TextSpan(text: '0', style: style),
      textDirection: Directionality.of(context),
      maxLines: 1,
    )..layout();

    return painter.width;
  }

  double _snapResultOffset(double targetOffset) {
    if (!mounted) {
      return targetOffset;
    }

    final double step = _resultCharacterStep(context);
    if (step <= 0) {
      return targetOffset;
    }

    return (targetOffset / step).round() * step;
  }

  void _scrollResultTo(double targetOffset, {bool animated = false}) {
    if (!_resultScrollController.hasClients) {
      return;
    }

    final double clampedOffset = targetOffset.clamp(
      0.0,
      math.max(0.0, _resultScrollController.position.maxScrollExtent),
    );

    _resultTargetOffset = clampedOffset;

    if ((clampedOffset - _resultScrollController.offset).abs() < 0.5) {
      _handleResultScroll();
      return;
    }

    if (animated) {
      _resultScrollController.animateTo(
        clampedOffset,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
      );
    } else {
      _resultScrollController.jumpTo(clampedOffset);
    }
  }

  void _maybePrefetchPrecision(
    BuildContext context,
    int direction,
    double currentOffset,
  ) {
    if (!_resultScrollController.hasClients || direction >= 0) {
      return;
    }

    final double step = _resultCharacterStep(context);
    final double prefetchThreshold = step * _precisionPrefetchDigits;

    if (currentOffset <= prefetchThreshold && !_isPrefetchingPrecision) {
      _preserveResultScrollOnUpdate = true;
      _pendingResultOffset = _snapResultOffset(
        currentOffset + (step * direction),
      );
      _isPrefetchingPrecision = true;
      widget.onAutoIncreasePrecisionRequested?.call();
    }
  }

  void _scrollResultByStep(
    BuildContext context,
    int direction, {
    bool animated = false,
  }) {
    if (!_resultScrollController.hasClients || direction == 0) {
      return;
    }

    final double step = _resultCharacterStep(context);
    final double currentTargetOffset = _snapResultOffset(
      _resultTargetOffset ?? _resultScrollController.offset,
    );
    final bool wasPrefetchingPrecision = _isPrefetchingPrecision;
    final double targetOffset = _snapResultOffset(
      currentTargetOffset + (step * direction),
    );

    _maybePrefetchPrecision(context, direction, currentTargetOffset);

    if (wasPrefetchingPrecision && _pendingResultOffset != null) {
      _pendingResultOffset = _snapResultOffset(
        _pendingResultOffset! + (step * direction),
      );
    }

    _scrollResultTo(targetOffset, animated: animated);
  }

  void _consumeSnappedDelta(BuildContext context, double delta, Axis axis) {
    if (!_resultScrollController.hasClients || delta == 0) {
      return;
    }

    final double step = _resultCharacterStep(context);
    if (step <= 0) {
      return;
    }

    if (axis == Axis.horizontal) {
      _resultHorizontalDragRemainder += delta;
      while (_resultHorizontalDragRemainder.abs() >= step) {
        final int direction = _resultHorizontalDragRemainder.isNegative
            ? 1
            : -1;
        _scrollResultByStep(context, direction);
        _resultHorizontalDragRemainder +=
            _resultHorizontalDragRemainder.isNegative ? step : -step;
      }
    } else {
      _resultVerticalDragRemainder += delta;
      while (_resultVerticalDragRemainder.abs() >= step) {
        final int direction = _resultVerticalDragRemainder.isNegative ? -1 : 1;
        _scrollResultByStep(context, direction);
        _resultVerticalDragRemainder += _resultVerticalDragRemainder.isNegative
            ? step
            : -step;
      }
    }
  }

  void _resetResultDragRemainders() {
    _resultHorizontalDragRemainder = 0;
    _resultVerticalDragRemainder = 0;
  }

  void _scheduleResultSnap(BuildContext context) {
    _resultSnapDebounce?.cancel();
    _resultSnapDebounce = Timer(const Duration(milliseconds: 80), () {
      if (!mounted || !_resultScrollController.hasClients) {
        return;
      }
      _scrollResultTo(
        _snapResultOffset(
          _resultTargetOffset ?? _resultScrollController.offset,
        ),
        animated: true,
      );
    });
  }

  void _handleResultPointerSignal(
    BuildContext context,
    PointerSignalEvent event,
  ) {
    if (event is! PointerScrollEvent) {
      return;
    }

    final bool isHorizontalScroll =
        event.scrollDelta.dx.abs() >= event.scrollDelta.dy.abs();
    final double dominantDelta = isHorizontalScroll
        ? event.scrollDelta.dx
        : event.scrollDelta.dy;

    if (dominantDelta == 0) {
      return;
    }

    final int direction = isHorizontalScroll
        ? (dominantDelta.isNegative ? 1 : -1)
        : (dominantDelta.isNegative ? -1 : 1);

    _scrollResultByStep(context, direction);
  }

  int? _currentDecimalDigitIndex(BuildContext context, String value) {
    if (!_resultScrollController.hasClients) {
      final int decimals = _decimalDigitCount(value);
      return decimals > 0 ? decimals : null;
    }

    final int decimalPointIndex = value.indexOf('.');
    if (decimalPointIndex == -1) {
      return null;
    }

    final int totalDecimalDigits = _decimalDigitCount(value);
    if (totalDecimalDigits == 0) {
      return null;
    }

    final double step = _resultCharacterStep(context);
    if (step <= 0) {
      return totalDecimalDigits;
    }

    final int scrolledCharacterSteps =
        ((_resultTargetOffset ?? _resultScrollController.offset) / step)
            .round();
    final int rightmostCharacterIndex =
        value.length - 1 - scrolledCharacterSteps;

    if (rightmostCharacterIndex <= decimalPointIndex) {
      return 0;
    }

    final int digitIndex = rightmostCharacterIndex - decimalPointIndex;
    return digitIndex.clamp(0, totalDecimalDigits);
  }

  int _decimalDigitCount(String value) {
    final int decimalPointIndex = value.indexOf('.');
    if (decimalPointIndex == -1 || decimalPointIndex >= value.length - 1) {
      return 0;
    }

    int count = 0;
    for (int i = decimalPointIndex + 1; i < value.length; i++) {
      final String char = value[i];
      if (_isNumericDigit(char)) {
        count++;
      }
    }
    return count;
  }

  bool _isNumericDigit(String char) {
    return char.codeUnitAt(0) >= 48 && char.codeUnitAt(0) <= 57;
  }

  String _digitIndicatorText(BuildContext context, String value) {
    if (value == 'Error') {
      return 'No digit position available';
    }

    final int decimalDigits = _decimalDigitCount(value);
    if (decimalDigits == 0) {
      return 'Integer result';
    }

    final int? currentDigit = _currentDecimalDigitIndex(context, value);
    if (currentDigit == null || currentDigit <= 0) {
      return 'Viewing integer part';
    }

    return 'Viewing calculated digit $currentDigit of $decimalDigits';
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleExpressionChanged);
    widget.focusNode.removeListener(_handleFocusChanged);
    _resultSnapDebounce?.cancel();
    _spinnerTimer?.cancel();
    _resultScrollController
      ..removeListener(_handleResultScroll)
      ..dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Widget _buildEmptyState(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;

    return IgnorePointer(
      child: AnimatedOpacity(
        duration: _contentAnimationDuration,
        curve: _emphasizedCurve,
        opacity: _showAnimatedEmptyState ? 1 : 0,
        child: AnimatedSlide(
          duration: _contentAnimationDuration,
          curve: _deceleratedCurve,
          offset: _showAnimatedEmptyState
              ? Offset.zero
              : const Offset(0, -0.08),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final bool compactHeight = constraints.maxHeight < 140;

              return Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: constraints.maxWidth),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(
                            begin: 0.96,
                            end: _showAnimatedEmptyState ? 1.0 : 0.96,
                          ),
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeOutBack,
                          builder: (context, value, child) {
                            return Transform.scale(scale: value, child: child);
                          },
                          child: Container(
                            padding: EdgeInsets.all(compactHeight ? 12 : 18),
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerHighest.withValues(
                                alpha: 0.38,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.ads_click,
                              size: compactHeight ? 28 : 42,
                              color: scheme.primary.withValues(alpha: 0.9),
                            ),
                          ),
                        ),
                        SizedBox(height: compactHeight ? 10 : 16),
                        Text(
                          'Enter an expression…',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: scheme.onSurface.withValues(alpha: 0.42),
                                fontSize: compactHeight ? 18 : null,
                              ),
                        ),
                        SizedBox(height: compactHeight ? 4 : 8),
                        Text(
                          'Click here to use your keyboard',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: scheme.onSurfaceVariant.withValues(
                                  alpha: 0.72,
                                ),
                                fontWeight: FontWeight.w700,
                                fontSize: compactHeight ? 12 : null,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildExpressionEditor(BuildContext context) {
    return Focus(
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent &&
            (event.logicalKey == LogicalKeyboardKey.enter ||
                event.logicalKey == LogicalKeyboardKey.numpadEnter)) {
          widget.onSubmitRequested();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.focusNode.requestFocus(),
        child: ClipRect(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Stack(
                children: [
                  Scrollbar(
                    controller: _scrollController,
                    thumbVisibility: _isFocused && _hasExpression,
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Align(
                          alignment: _showAnimatedEmptyState
                              ? Alignment.center
                              : Alignment.topLeft,
                          child: AnimatedPadding(
                            duration: _contentAnimationDuration,
                            curve: _deceleratedCurve,
                            padding: EdgeInsets.only(
                              top: _showAnimatedEmptyState ? 36 : 8,
                              bottom: 8,
                              right: 8,
                            ),
                            child: AnimatedOpacity(
                              duration: _contentAnimationDuration,
                              curve: _emphasizedCurve,
                              opacity: _showAnimatedEmptyState ? 0.02 : 1,
                              child: MathField(
                                controller: widget.controller,
                                focusNode: widget.focusNode,
                                opensKeyboard: false,
                                onSubmitted: (_) => widget.onSubmitRequested(),
                                decoration: InputDecoration(
                                  border: InputBorder.none,
                                  isCollapsed: true,
                                  errorText: widget.errorText,
                                  helperText: widget.helperText,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 8.0,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(child: _buildEmptyState(context)),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required BuildContext context,
    required Widget child,
    required VoidCallback? onPressed,
    required String tooltip,
  }) {
    return Tooltip(
      message: tooltip,
      child: AnimatedScale(
        duration: _contentAnimationDuration,
        curve: Curves.easeOutBack,
        scale: _hasResult ? 1 : 0.94,
        child: IconButton.filledTonal(
          iconSize: 32,
          onPressed: onPressed,
          style: IconButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            padding: const EdgeInsets.all(14),
          ),
          icon: child,
        ),
      ),
    );
  }

  Widget _buildResultViewport(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color panelBackgroundColor = _isFocused
        ? scheme.surfaceContainerLowest
        : scheme.surface;
    final String effectiveResult = _effectiveResult;

    return Stack(
      children: [
        Align(
          alignment: Alignment.center,
          child: SizedBox(
            height: 60,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (_) => _resetResultDragRemainders(),
              onVerticalDragStart: (_) => _resetResultDragRemainders(),
              onHorizontalDragUpdate: (details) {
                _consumeSnappedDelta(
                  context,
                  details.delta.dx,
                  Axis.horizontal,
                );
              },
              onVerticalDragUpdate: (details) {
                _consumeSnappedDelta(context, details.delta.dy, Axis.vertical);
              },
              onHorizontalDragEnd: (_) {
                _resetResultDragRemainders();
                _scheduleResultSnap(context);
              },
              onVerticalDragEnd: (_) {
                _resetResultDragRemainders();
                _scheduleResultSnap(context);
              },
              onHorizontalDragCancel: _resetResultDragRemainders,
              onVerticalDragCancel: _resetResultDragRemainders,
              child: Listener(
                behavior: HitTestBehavior.opaque,
                onPointerSignal: (event) =>
                    _handleResultPointerSignal(context, event),
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: ScrollConfiguration(
                        behavior: const MaterialScrollBehavior().copyWith(
                          dragDevices: {
                            PointerDeviceKind.mouse,
                            PointerDeviceKind.touch,
                            PointerDeviceKind.trackpad,
                            PointerDeviceKind.stylus,
                            PointerDeviceKind.invertedStylus,
                          },
                        ),
                        child: SingleChildScrollView(
                          controller: _resultScrollController,
                          scrollDirection: Axis.horizontal,
                          reverse: true,
                          physics: const NeverScrollableScrollPhysics(),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 12,
                            ),
                            child: AnimatedSwitcher(
                              duration: _resultAnimationDuration,
                              switchInCurve: _emphasizedCurve,
                              switchOutCurve: Curves.easeInCubic,
                              transitionBuilder: (child, animation) {
                                return FadeTransition(
                                  opacity: animation,
                                  child: child,
                                );
                              },
                              child: _showSpinner
                                  ? const Padding(
                                      key: ValueKey<String>('result-spinner'),
                                      padding: EdgeInsets.only(right: 8.0),
                                      child: SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    )
                                  : Text(
                                      effectiveResult,
                                      key: const ValueKey<String>(
                                        'result-text',
                                      ),
                                      maxLines: 1,
                                      softWrap: false,
                                      style: _resultTextStyle(context).copyWith(
                                        color: _hasResult
                                            ? scheme.onSurface
                                            : scheme.onSurfaceVariant
                                                  .withValues(alpha: 0.72),
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    IgnorePointer(
                      child: AnimatedOpacity(
                        duration: _resultAnimationDuration,
                        curve: _emphasizedCurve,
                        opacity: _showLeftOverflowIndicator ? 1 : 0,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            width: 36,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: [
                                  panelBackgroundColor,
                                  panelBackgroundColor.withValues(alpha: 0.92),
                                  panelBackgroundColor.withValues(alpha: 0.0),
                                ],
                                stops: const [0.0, 0.55, 1.0],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          right: 0,
          bottom: 0,
          child: AnimatedBuilder(
            animation: _resultScrollController,
            builder: (context, child) {
              return Text(
                _digitIndicatorText(context, effectiveResult),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.85),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildResultPanel(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool enableCopy = widget.resultText.isNotEmpty;

    return AnimatedOpacity(
      duration: _resultAnimationDuration,
      curve: _emphasizedCurve,
      opacity: _hasResult ? 1 : 0.78,
      child: AnimatedSlide(
        duration: _resultAnimationDuration,
        curve: _deceleratedCurve,
        offset: _hasResult ? Offset.zero : const Offset(0, 0.08),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
          child: Row(
            children: [
              _buildActionButton(
                context: context,
                tooltip: 'Copy result',
                onPressed: enableCopy
                    ? () {
                        Clipboard.setData(
                          ClipboardData(text: widget.resultText),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Result copied to clipboard'),
                          ),
                        );
                      }
                    : null,
                child: const Icon(Icons.copy),
              ),
              const SizedBox(width: 8),
              _buildActionButton(
                context: context,
                tooltip: 'Increase precision',
                onPressed: widget.onIncreasePrecisionRequested,
                child: SvgPicture.asset(
                  'assets/icons/AddPrecisionIcon.svg',
                  width: 32,
                  height: 32,
                  colorFilter: ColorFilter.mode(
                    scheme.onSecondaryContainer,
                    BlendMode.srcIn,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _buildActionButton(
                context: context,
                tooltip: 'Toggle fraction / decimal',
                onPressed: widget.onToggleFractionRequested,
                child: SvgPicture.asset(
                  'assets/icons/SwitchIcon.svg',
                  width: 32,
                  height: 32,
                  colorFilter: ColorFilter.mode(
                    scheme.onSecondaryContainer,
                    BlendMode.srcIn,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: _buildResultViewport(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSubmitButton(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final bool emphasized = _hasExpression || _isFocused;

    return AnimatedSlide(
      duration: _contentAnimationDuration,
      curve: _deceleratedCurve,
      offset: emphasized ? Offset.zero : const Offset(0.08, 0),
      child: AnimatedScale(
        duration: _contentAnimationDuration,
        curve: Curves.easeOutBack,
        scale: emphasized ? 1 : 0.92,
        child: FilledButton(
          onPressed: widget.onSubmitRequested,
          style: FilledButton.styleFrom(
            backgroundColor: emphasized
                ? scheme.primary
                : scheme.primary.withValues(alpha: 0.82),
            foregroundColor: scheme.onPrimary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            padding: const EdgeInsets.all(24),
            elevation: emphasized ? 4 : 0,
          ),
          child: AnimatedDefaultTextStyle(
            duration: _contentAnimationDuration,
            curve: _emphasizedCurve,
            style: TextStyle(
              fontSize: emphasized ? 30 : 28,
              fontWeight: FontWeight.bold,
              color: scheme.onPrimary,
            ),
            child: const Text('='),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _syncLocalInteractionState();

    final ColorScheme scheme = Theme.of(context).colorScheme;
    final Color borderColor = _isFocused
        ? scheme.primary.withValues(alpha: 0.65)
        : scheme.outlineVariant;
    final Color backgroundColor = _isFocused
        ? scheme.surfaceContainerLowest
        : scheme.surface;
    final List<BoxShadow> shadows = _isFocused
        ? [
            BoxShadow(
              color: scheme.primary.withValues(alpha: 0.12),
              blurRadius: 28,
              spreadRadius: 1,
              offset: const Offset(0, 10),
            ),
          ]
        : [
            BoxShadow(
              color: scheme.shadow.withValues(alpha: 0.04),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ];

    return AnimatedContainer(
      duration: _containerAnimationDuration,
      curve: _emphasizedCurve,
      margin: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor, width: _isFocused ? 2.2 : 2),
        boxShadow: shadows,
      ),
      child: Column(
        children: [
          Expanded(
            flex: _hasResult ? 3 : 5,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(child: _buildExpressionEditor(context)),
                  const SizedBox(width: 16),
                  _buildSubmitButton(context),
                ],
              ),
            ),
          ),
          AnimatedSwitcher(
            duration: _resultAnimationDuration,
            switchInCurve: _deceleratedCurve,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              final Animation<Offset> slide = Tween<Offset>(
                begin: const Offset(0, 0.12),
                end: Offset.zero,
              ).animate(animation);
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(position: slide, child: child),
              );
            },
            child: _hasResult
                ? Column(
                    key: const ValueKey<String>('result-panel-visible'),
                    children: [
                      Divider(
                        height: 1,
                        thickness: 2,
                        color: scheme.outlineVariant,
                      ),
                      SizedBox(
                        height: _resultPanelHeight,
                        child: _buildResultPanel(context),
                      ),
                    ],
                  )
                : const SizedBox(
                    key: ValueKey<String>('result-panel-hidden'),
                    height: 0,
                  ),
          ),
        ],
      ),
    );
  }
}
