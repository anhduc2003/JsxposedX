import 'dart:convert';
import 'dart:io';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

class V extends RecursiveAstVisitor<void> {
  V(this.file, this.content, this.out);
  final String file; final String content; final List<Map<String, Object?>> out;
  @override
  void visitConditionalExpression(ConditionalExpression node) {
    final cond = node.condition.toSource().trim();
    if (cond.endsWith('isZh')) {
      final t = node.thenExpression; final e = node.elseExpression;
      final tStr = t is StringInterpolation || t is SimpleStringLiteral;
      final eStr = e is StringInterpolation || e is SimpleStringLiteral;
      if (tStr && eStr) {
        final zhSrc = content.substring(t.offset, t.end);
        final enSrc = content.substring(e.offset, e.end);
        if (zhSrc.contains(r'$') || enSrc.contains(r'$')) {
          out.add({
            'file': file,
            'cond': cond,
            'zh': zhSrc,
            'en': enSrc,
            'start': node.offset,
            'end': node.end,
          });
        }
      }
    }
    super.visitConditionalExpression(node);
  }
}

void main() {
  final out = <Map<String, Object?>>[];
  for (final f in Directory('/workspace/jsxposedx/lib').listSync(recursive: true).whereType<File>()) {
    if (!f.path.endsWith('.dart') || f.path.contains('/l10n/')) continue;
    final c = f.readAsStringSync();
    if (!c.contains('isZh')) continue;
    final unit = parseString(content: c, path: f.path, throwIfDiagnostics: false).unit;
    unit.accept(V(f.path.replaceFirst('/workspace/jsxposedx/lib/', ''), c, out));
  }
  File('/home/user/.capy/work/vi/interp_sites.json').writeAsStringSync(
      const JsonEncoder.withIndent(' ').convert(out));
  stdout.writeln('sites: ${out.length}');
  final uniqueZh = out.map((e) => e['zh']).toSet().length;
  stdout.writeln('unique zh: $uniqueZh');
}
