// Temporary codemod (not committed): converts inline zh/en ternaries into
// locale-aware helpers.
import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

class Edit {
  Edit(this.start, this.end, this.replacement);
  final int start;
  final int end;
  final String replacement;
}

class Collector extends RecursiveAstVisitor<void> {
  Collector(this.content);
  final String content;
  final List<Edit> edits = [];
  final Map<String, String> pairs = {}; // zh -> en
  int skipped = 0;

  @override
  void visitConditionalExpression(ConditionalExpression node) {
    final cond = node.condition.toSource().trim();
    final thenN = node.thenExpression;
    final elseN = node.elseExpression;
    if ((cond == 'context.isZh' || cond == 'isZh' || cond == '_isZh') &&
        thenN is SimpleStringLiteral &&
        elseN is SimpleStringLiteral) {
      final zh = thenN.value;
      final en = elseN.value;
      final isAssetPair = zh.startsWith('assets/') || en.startsWith('assets/');
      final isLangCodePair = zh == 'zh' && en == 'en';
      if (isAssetPair || isLangCodePair) {
        skipped += 1;
      } else if (zh == en) {
        edits.add(
          Edit(node.offset, node.end, content.substring(thenN.offset, thenN.end)),
        );
      } else {
        final zhLit = content.substring(thenN.offset, thenN.end);
        final enLit = content.substring(elseN.offset, elseN.end);
        final call = cond == 'context.isZh'
            ? 'context.tr($zhLit, $enLit)'
            : 'appText($zhLit, $enLit)';
        edits.add(Edit(node.offset, node.end, call));
        pairs[zh] = en;
      }
    }
    super.visitConditionalExpression(node);
  }
}

String rel(String p) => p.replaceFirst('/workspace/jsxposedx/', '');

void main(List<String> args) {
  final write = args.contains('--write');
  final root = Directory('/workspace/jsxposedx/lib');
  final files = root
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .where((f) => !f.path.contains('/lib/l10n/'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  final allPairs = <String, String>{};
  var touched = 0;
  var totalEdits = 0;
  var skipped = 0;
  for (final file in files) {
    var content = file.readAsStringSync();
    if (!content.contains('isZh')) continue;
    final unit =
        parseString(content: content, path: file.path, throwIfDiagnostics: false)
            .unit;
    final c = Collector(content);
    unit.accept(c);
    if (c.edits.isEmpty) continue;
    skipped += c.skipped;
    allPairs.addAll(c.pairs);
    final sorted = [...c.edits]..sort((a, b) => b.start.compareTo(a.start));
    for (final e in sorted) {
      content = content.replaceRange(e.start, e.end, e.replacement);
    }
    // Ensure needed imports exist.
    final needsAppText = content.contains('appText(');
    final imports = <String>{
      if (needsAppText) "import 'package:JsxposedX/l10n/app_text.dart';",
    };
    if (imports.isNotEmpty && !content.contains("l10n/app_text.dart")) {
      final lines = content.split('\n');
      var lastImport = -1;
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].trimLeft().startsWith('import ')) lastImport = i;
      }
      if (lastImport >= 0) {
        lines.insertAll(lastImport + 1, imports.toList());
        content = lines.join('\n');
      }
    }
    touched += 1;
    totalEdits += c.edits.length;
    if (write) file.writeAsStringSync(content);
  }
  final outPath = '/home/user/.capy/work/vi/inline_pairs.json';
  File(outPath).writeAsStringSync(
    const JsonEncoder.withIndent(' ').convert(allPairs),
  );
  stdout.writeln(
    'files=$touched edits=$totalEdits skipped=$skipped uniqueZh=${allPairs.length} write=$write',
  );
  if (!write) stdout.writeln('sample: ${allPairs.entries.take(3).toList()}');
}
