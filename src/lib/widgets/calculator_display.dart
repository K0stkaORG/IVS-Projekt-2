import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
    this.onToggleFractionRequested,
    this.errorText,
    this.helperText,
  });

  final MathFieldEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSubmitRequested;
  final VoidCallback? onIncreasePrecisionRequested;
  final VoidCallback? onToggleFractionRequested;
  final String resultText;
  final String? errorText;
  final String? helperText;

  @override
  State<CalculatorDisplay> createState() => _CalculatorDisplayState();
}

class _CalculatorDisplayState extends State<CalculatorDisplay> {
  late final ScrollController _scrollController = ScrollController();
  late final ScrollController _resultScrollController = ScrollController()
    ..addListener(_handleResultScroll);

  bool _showLeftOverflowIndicator = false;
  double _resultScrollDragRemainder = 0;
  bool _preserveResultScrollOnUpdate = false;
  double? _pendingResultOffset;
  bool _isPrefetchingPrecision = false;

  @override
  void initState() {
    super.initState();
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
    if (oldWidget.resultText != widget.resultText) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_resultScrollController.hasClients) {
          return;
        }

        if (_preserveResultScrollOnUpdate) {
          final double step = _resultCharacterStep(context);
          final int addedCharacters =
              widget.resultText.length - oldWidget.resultText.length;
          final double compensationOffset =
              math.max(0, addedCharacters - 1) * step;
          final double targetOffset =
              ((_pendingResultOffset ?? 0) + compensationOffset).clamp(
                0.0,
                _resultScrollController.position.maxScrollExtent,
              );
          _resultScrollController.jumpTo(targetOffset);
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

  void _jumpResultToTrailingEdge() {
    if (!_resultScrollController.hasClients) {
      return;
    }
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

  void _scrollResultBy(double delta) {
    if (!_resultScrollController.hasClients) {
      return;
    }

    final position = _resultScrollController.position;
    final double targetOffset = (_resultScrollController.offset + delta).clamp(
      0.0,
      math.max(0.0, position.maxScrollExtent),
    );

    if (targetOffset != _resultScrollController.offset) {
      _resultScrollController.jumpTo(targetOffset);
    }
  }

  void _scrollResultOrIncreasePrecision(BuildContext context, int direction) {
    if (!_resultScrollController.hasClients || direction == 0) {
      return;
    }

    final double step = _resultCharacterStep(context);
    final double currentOffset = _resultScrollController.offset;
    const int precisionPrefetchDigits = 5;
    final double prefetchThreshold = step * precisionPrefetchDigits;

    if (direction < 0 &&
        currentOffset <= prefetchThreshold &&
        !_isPrefetchingPrecision) {
      _preserveResultScrollOnUpdate = true;
      _pendingResultOffset =
          currentOffset + (step * (precisionPrefetchDigits - 1));
      _isPrefetchingPrecision = true;
      widget.onIncreasePrecisionRequested?.call();
    }

    _scrollResultBy(step * direction);
  }

  void _handleResultPointerSignal(
    BuildContext context,
    PointerSignalEvent event,
  ) {
    if (event is! PointerScrollEvent) {
      return;
    }

    final double delta = event.scrollDelta.dy.abs() > event.scrollDelta.dx.abs()
        ? -event.scrollDelta.dy
        : -event.scrollDelta.dx;

    if (delta == 0) {
      return;
    }

    _scrollResultOrIncreasePrecision(context, delta.isNegative ? -1 : 1);
  }

  @override
  void dispose() {
    _resultScrollController
      ..removeListener(_handleResultScroll)
      ..dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant,
          width: 2,
        ),
      ),
      child: Column(
        children: [
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Focus(
                      onKeyEvent: (node, event) {
                        if (event is KeyDownEvent &&
                            (event.logicalKey == LogicalKeyboardKey.enter ||
                                event.logicalKey ==
                                    LogicalKeyboardKey.numpadEnter)) {
                          widget.onSubmitRequested();
                          return KeyEventResult.handled;
                        }
                        return KeyEventResult.ignored;
                      },
                      child: ClipRect(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            return Scrollbar(
                              controller: _scrollController,
                              child: SingleChildScrollView(
                                controller: _scrollController,
                                child: Container(
                                  alignment: Alignment.centerLeft,
                                  constraints: BoxConstraints(
                                    minHeight: constraints.maxHeight,
                                  ),
                                  child: MathField(
                                    controller: widget.controller,
                                    focusNode: widget.focusNode,
                                    opensKeyboard: false,
                                    onSubmitted: (_) =>
                                        widget.onSubmitRequested(),
                                    decoration: InputDecoration(
                                      border: InputBorder.none,
                                      isCollapsed: true,
                                      errorText: widget.errorText,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            vertical: 8.0,
                                          ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  FilledButton(
                    onPressed: widget.onSubmitRequested,
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.all(24),
                    ),
                    child: const Text(
                      '=',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Divider(
            height: 1,
            thickness: 2,
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          Expanded(
            flex: 2,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 8.0,
              ),
              child: Row(
                children: [
                  IconButton.filledTonal(
                    iconSize: 32,
                    onPressed: () {
                      if (widget.resultText.isNotEmpty) {
                        Clipboard.setData(
                          ClipboardData(text: widget.resultText),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Result copied to clipboard'),
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.copy),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    onPressed: widget.onIncreasePrecisionRequested,
                    icon: SvgPicture.asset(
                      'assets/icons/AddPrecisionIcon.svg',
                      width: 32,
                      height: 32,
                      colorFilter: ColorFilter.mode(
                        Theme.of(context).colorScheme.onSecondaryContainer,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    onPressed: widget.onToggleFractionRequested,
                    icon: SvgPicture.asset(
                      'assets/icons/SwitchIcon.svg',
                      width: 32,
                      height: 32,
                      colorFilter: ColorFilter.mode(
                        Theme.of(context).colorScheme.onSecondaryContainer,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onVerticalDragStart: (_) {
                        _resultScrollDragRemainder = 0;
                      },
                      onHorizontalDragStart: (_) {
                        _resultScrollDragRemainder = 0;
                      },
                      onVerticalDragUpdate: (details) {
                        final double step = _resultCharacterStep(context);
                        _resultScrollDragRemainder -= details.delta.dy;
                        while (_resultScrollDragRemainder.abs() >= step) {
                          _scrollResultOrIncreasePrecision(
                            context,
                            _resultScrollDragRemainder.isNegative ? -1 : 1,
                          );
                          _resultScrollDragRemainder +=
                              _resultScrollDragRemainder.isNegative
                              ? step
                              : -step;
                        }
                      },
                      onHorizontalDragUpdate: (details) {
                        final double step = _resultCharacterStep(context);
                        _resultScrollDragRemainder += details.delta.dx;
                        while (_resultScrollDragRemainder.abs() >= step) {
                          _scrollResultOrIncreasePrecision(
                            context,
                            _resultScrollDragRemainder.isNegative ? -1 : 1,
                          );
                          _resultScrollDragRemainder +=
                              _resultScrollDragRemainder.isNegative
                              ? step
                              : -step;
                        }
                      },
                      onVerticalDragEnd: (_) {
                        _resultScrollDragRemainder = 0;
                      },
                      onHorizontalDragEnd: (_) {
                        _resultScrollDragRemainder = 0;
                      },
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
                                behavior: const MaterialScrollBehavior()
                                    .copyWith(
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
                                  physics: const ClampingScrollPhysics(),
                                  child: Padding(
                                    padding: const EdgeInsets.only(left: 20),
                                    child: Text(
                                      widget.resultText.isEmpty
                                          ? '0'
                                          : widget.resultText,
                                      maxLines: 1,
                                      softWrap: false,
                                      style: _resultTextStyle(context),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (_showLeftOverflowIndicator)
                              IgnorePointer(
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Container(
                                    width: 28,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                        colors: [
                                          Theme.of(context).colorScheme.surface,
                                          Theme.of(context).colorScheme.surface
                                              .withValues(alpha: 0.9),
                                          Theme.of(context).colorScheme.surface
                                              .withValues(alpha: 0.0),
                                        ],
                                        stops: const [0.0, 0.45, 1.0],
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
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
