import 'dart:isolate';

import 'package:math_core/math_core.dart';
import 'package:syntax_tree/evaluation_result.dart';
import 'package:syntax_tree/syntax_tree.dart';

/// Evaluates the provided [tree] inside an isolate and returns a formatted result.
///
/// This helper offloads heavy evaluation to a background isolate, keeping the UI
/// responsive. The returned tuple contains the updated syntax tree and the
/// formatted result string.
Future<(SyntaxTree, String)> runEvaluateIsolate(
  SyntaxTree tree,
  int precision,
  bool showAsDecimal,
) {
  return Isolate.run(() {
    MathCore.evaluate(tree, precision);

    final value = tree.root?.value;
    if (value == null) {
      throw FormatException('Evaluation did not produce a result.');
    }

    final String formattedResult = (value is RationalResult && showAsDecimal)
        ? value.decimalValue
        : value.toString();

    return (tree, formattedResult);
  });
}
