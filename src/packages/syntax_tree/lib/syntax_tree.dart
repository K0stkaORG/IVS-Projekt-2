import 'package:syntax_tree/utils.dart';
import 'package:syntax_tree/expression.dart';
import 'package:syntax_tree/parser.dart';

class SyntaxTree {
  Expression? root;

  SyntaxTree([this.root]);

  /// Clears the syntax tree by setting the root to null.
  void clear() {
    root = null;
  }

  void parseEquation(String equation) {
    clear();
    root = EquationParser(equation).parse();
  }

  void printTree() {
    printSyntaxTree(this);
  }
}
