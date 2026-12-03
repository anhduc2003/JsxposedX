import 'dart:io';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

class V extends RecursiveAstVisitor<void> {
  V(this.file, this.out);
  final String file; final List<String> out;
  @override
  void visitConditionalExpression(ConditionalExpression node) {
    final cond = node.condition.toSource().trim();
    if (cond.endsWith('isZh')) {
      final t = node.thenExpression; final e = node.elseExpression;
      if ((t is StringInterpolation || e is StringInterpolation) &&
          (t is StringInterpolation ? true : t is SimpleStringLiteral)) {
        out.add('$file:${node.offset}: ${t.toSource().replaceAll('\n', ' ')}');
      }
    }
    super.visitConditionalExpression(node);
  }
}
void main() {
  final out = <String>[];
  for (final f in Directory('/workspace/jsxposedx/lib').listSync(recursive: true).whereType<File>()) {
    if (!f.path.endsWith('.dart') || f.path.contains('/l10n/')) continue;
    final c = f.readAsStringSync();
    if (!c.contains('isZh')) continue;
    final unit = parseString(content: c, path: f.path, throwIfDiagnostics: false).unit;
    unit.accept(V(f.path.replaceFirst('/workspace/jsxposedx/lib/', ''), out));
  }
  stdout.writeln('interpolated isZh sites: ${out.length}');
  for (final line in out.take(15)) stdout.writeln(line);
}
