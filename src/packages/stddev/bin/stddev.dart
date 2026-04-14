import 'dart:io';

import 'package:math_core/math_core.dart';
import 'package:syntax_tree/evaluation_result.dart';
import 'package:syntax_tree/expression_types.dart';
import 'package:syntax_tree/syntax_tree.dart';

/// Command line tool that calculates the standard deviation of a list of numbers read from stdin.
/// Internally it uses [MathCore] - constructive real arithmetic package
///
/// Usage:
///   dart stddev.dart < numbers.txt (numbers.txt contains a list of numbers separated by whitespace)
///
/// Output:
///   One number printed to stdout (the standard deviation)

/// Formula for standard deviation:
///   stddev = sqrt( 1/(n - 1) * (sum((x_i - x_sum)^2)) )
///
///   x_sum = sum(x_i) / n

void main(List<String> args) {
  final xSum = DivExpression(
    leftArg: LiteralExpression(
      value: RationalResult(numerator: BigInt.zero, denominator: BigInt.one),
    ), // <-- this will be replaced with the sum of the numbers read from stdin
    rightArg: LiteralExpression(
      value:
          null, // <-- this will be replaced with the number of numbers read from stdin
    ),
  );

  final tree = SyntaxTree(
    SqrtExpression(
      arg: MulExpression(
        leftArg: LiteralExpression(value: null),
        rightArg: LiteralExpression(
          value: RationalResult(
            numerator: BigInt.zero,
            denominator: BigInt.one,
          ),
        ), // <-- this will be replaced with the sum of the squares of the numbers read from stdin - xSum
      ),
    ),
  );

  MulExpression sumOfSquares =
      ((tree.root as SqrtExpression).arg as MulExpression);

  int n = 0;

  while (true) {
    final line = stdin.readLineSync();

    if (line == null) break;

    final numbers = line
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .map(BigInt.parse);

    for (final number in numbers) {
      n++;

      xSum.leftArg = AddExpression(
        leftArg: xSum.leftArg,
        rightArg: LiteralExpression(
          value: RationalResult(numerator: number, denominator: BigInt.one),
        ),
      );

      sumOfSquares.rightArg = AddExpression(
        leftArg: PwrExpression(
          leftArg: SubExpression(
            leftArg: LiteralExpression(
              value: RationalResult(numerator: number, denominator: BigInt.one),
            ),
            rightArg: xSum,
          ),
          rightArg: LiteralExpression(
            value: RationalResult(
              numerator: BigInt.two,
              denominator: BigInt.one,
            ),
          ),
        ),
        rightArg: sumOfSquares.rightArg,
      );
    }
  }

  ((tree.root as SqrtExpression).arg as MulExpression).leftArg!.value =
      RationalResult(numerator: BigInt.one, denominator: BigInt.from(n - 1));

  xSum.rightArg!.value = RationalResult(
    numerator: BigInt.from(n),
    denominator: BigInt.one,
  );

  MathCore.evaluate(tree, 10);

  print(debugStringifySyntaxTree(tree));

  print(tree.root!.value!.value);
}

String debugStringifySyntaxTree(SyntaxTree tree) {
  final colors = [
    '\x1B[31m', // red
    '\x1B[33m', // yellow
    '\x1B[32m', // green
    '\x1B[36m', // cyan
    '\x1B[34m', // blue
    '\x1B[35m', // magenta
  ];
  final reset = '\x1B[0m';

  String stringify(dynamic expr, int depth) {
    if (expr == null) return "null";

    String lParen = "${colors[depth % colors.length]}($reset";
    String rParen = "${colors[depth % colors.length]})$reset";

    if (expr is LiteralExpression) return "${expr.value?.value}";
    if (expr is AddExpression)
      return "$lParen${stringify(expr.leftArg, depth + 1)} + ${stringify(expr.rightArg, depth + 1)}$rParen";
    if (expr is SubExpression)
      return "$lParen${stringify(expr.leftArg, depth + 1)} - ${stringify(expr.rightArg, depth + 1)}$rParen";
    if (expr is MulExpression)
      return "$lParen${stringify(expr.leftArg, depth + 1)} * ${stringify(expr.rightArg, depth + 1)}$rParen";
    if (expr is DivExpression)
      return "$lParen${stringify(expr.leftArg, depth + 1)} / ${stringify(expr.rightArg, depth + 1)}$rParen";
    if (expr is PwrExpression)
      return "$lParen${stringify(expr.leftArg, depth + 1)} ^ ${stringify(expr.rightArg, depth + 1)}$rParen";
    if (expr is SqrtExpression)
      return "sqrt$lParen${stringify(expr.arg, depth + 1)}$rParen";
    if (expr is FactExpression)
      return "$lParen${stringify(expr.arg, depth + 1)}!$rParen";
    return expr.runtimeType.toString();
  }

  return stringify(tree.root, 0);
}
