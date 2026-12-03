// Temporary codemod scanner (not committed).
import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

class ScanResult {
  final List<Map<String, Object?>> sites = [];
}

class Visitor extends RecursiveAstVisitor<void> {
  Visitor(this.file, this.content, this.out);

  final String file;
  final String content;
  final ScanResult out;

  @override
  void visitConditionalExpression(ConditionalExpression node) {
    final cond = node.condition.toSource().trim();
    if (cond == 'context.isZh' || cond == 'isZh' || cond == '_isZh') {
      final thenN = node.thenExpression;
      final elseN = node.elseExpression;
      final thenIsStr = thenN is SimpleStringLiteral;
      final elseIsStr = elseN is SimpleStringLiteral;
      if (thenIsStr && elseIsStr) {
        out.sites.add({
          'file': file,
          'line': node.offset,
          'cond': cond,
          'zh': (thenN as SimpleStringLiteral).value,
          'en': (elseN as SimpleStringLiteral).value,
          'zhHasInterp': thenN.value.contains(r'$'),
          'enHasInterp': elseN.value.contains(r'$'),
          'zhLiteral': content.substring(thenN.offset, thenN.end),
          'enLiteral': content.substring(elseN.offset, elseN.end),
          'start': node.offset,
          'end': node.end,
        });
      }
    }
    super.visitConditionalExpression(node);
  }
}

void main(List<String> args) {
  final root = Directory('/workspace/jsxposedx/lib');
  final result = ScanResult();
  final files = root
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .where((f) => !f.path.contains('/lib/l10n/'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  for (final file in files) {
    final content = file.readAsStringSync();
    if (!content.contains('isZh')) continue;
    final unit = parseString(
      content: content,
      path: file.path,
      throwIfDiagnostics: false,
    ).unit;
    unit.accept(Visitor(file.path, content, result));
  }
  final outPath = args.isEmpty
      ? '/home/user/.capy/work/vi/iszh_sites.json'
      : args.first;
  File(outPath).writeAsStringSync(
    const JsonEncoder.withIndent(' ').convert(result.sites),
  );
  final interp = result.sites.where((s) => s['zhHasInterp'] == true).length;
  stdout.writeln('sites=${result.sites.length} interpolated=${interp}');
  final byCond = <String, int>{};
  for (final s in result.sites) {
    byCond.update(s['cond'] as String, (v) => v + 1, ifAbsent: () => 1);
  }
  stdout.writeln('byCond=$byCond');
  final uniqueZh = result.sites.map((s) => s['zh']).toSet().length;
  stdout.writeln('uniqueZh=$uniqueZh');
}
