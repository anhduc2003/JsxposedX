// Temporary codemod (not committed): wraps Chinese-only UI literals in trZh().
import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

const Set<String> _uiNamedArgs = {
  'label',
  'labelText',
  'hintText',
  'hint',
  'title',
  'subtitle',
  'tooltip',
  'message',
  'content',
  'text',
  'description',
  'helperText',
  'errorText',
  'semanticLabel',
  'placeholder',
  'confirmText',
  'cancelText',
  'header',
  'caption',
  'emptyText',
  'errorMessage',
  'successMessage',
  'warningMessage',
  'dialogTitle',
  'buttonText',
  'detail',
  'summary',
  'subMessage',
};

const Set<String> _uiCtors = {'Text', 'TextSpan', 'Tooltip', 'RichText'};

const Set<String> _uiCalls = {
  'showToast',
  'showErrorToast',
  'showSuccessToast',
  'showWarningToast',
  'showInfoToast',
};

/// Positions that render text but were not covered by the first pass.
bool _isTextPosition(AstNode? parent) {
  if (parent is ReturnStatement || parent is ExpressionFunctionBody) {
    return true;
  }
  if (parent is SwitchExpressionCase) return true;
  if (parent is ConditionalExpression) {
    return !identical(parent.condition, parent.thenExpression) &&
        !identical(parent.condition, parent.elseExpression);
  }
  return false;
}

class Edit {
  Edit(this.start, this.end, this.replacement);
  final int start;
  final int end;
  final String replacement;
}

class V extends RecursiveAstVisitor<void> {
  V(this.file, this.content);
  final String file;
  final String content;
  final List<Edit> edits = [];
  final Set<int> pending = {};
  final Map<String, String> wrapped = {};

  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    if (!RegExp(r'[\u4e00-\u9fff]').hasMatch(node.value)) {
      super.visitSimpleStringLiteral(node);
      return;
    }
    if (pending.contains(node.offset)) {
      super.visitSimpleStringLiteral(node);
      return;
    }
    final parent = node.parent;
    var shouldWrap = false;
    if (node.parent is NamedExpression) {
      final parent = node.parent as NamedExpression;
      final name = parent.name.label.name;
      if (name == 'zh' || name == 'en') {
        // Localized through a zh/en helper: no wrapping, dictionary only.
        shouldWrap = false;
      } else if (_uiNamedArgs.contains(name)) {
        shouldWrap = true;
      }
    } else if (node.parent is ArgumentList) {
      final parent = node.parent as ArgumentList;
      final gp = parent.parent;
      final positional = parent.arguments.isNotEmpty &&
          identical(parent.arguments.first, node);
      if (positional && gp is InstanceCreationExpression) {
        shouldWrap = _uiCtors.contains(gp.constructorName.type.name.lexeme);
      } else if (positional && gp is MethodInvocation) {
        final name = gp.methodName.name;
        shouldWrap = _uiCalls.contains(name) ||
            name == 'Text' ||
            (name.isNotEmpty && name[0].toUpperCase() == name[0]);
      }
    } else if (_isTextPosition(node.parent)) {
      shouldWrap = true;
    } else if (node.parent is MapLiteralEntry && identical((node.parent as MapLiteralEntry).value, node)) {
      shouldWrap = true;
    } else if (node.parent is ListLiteral) {
      shouldWrap = true;
    }
    if (shouldWrap && parent is NamedExpression) {
      final argValue = parent.expression;
      if (argValue is MethodInvocation && argValue.methodName.name == 'trZh') {
        shouldWrap = false;
      }
    }
    if (!shouldWrap) {
      super.visitSimpleStringLiteral(node);
      return;
    }
    final literal = content.substring(node.offset, node.end);
    edits.add(Edit(node.offset, node.end, 'trZh($literal)'));
    wrapped[node.value] = node.value;
    _stripConst(node);
    super.visitSimpleStringLiteral(node);
  }

  void _stripConst(AstNode node) {
    AstNode? current = node.parent;
    while (current != null) {
      if (current is InstanceCreationExpression && current.keyword != null) {
        final kw = current.keyword!;
        edits.add(Edit(kw.offset, kw.end + 1, ''));
        return;
      }
      if (current is TypedLiteral && current.constKeyword != null) {
        final kw = current.constKeyword!;
        edits.add(Edit(kw.offset, kw.end + 1, ''));
        return;
      }
      if (current is VariableDeclarationList && current.keyword != null) {
        final kw = current.keyword!;
        edits.add(Edit(kw.offset, kw.end, 'final'));
        return;
      }
      current = current.parent;
    }
  }
}

void main(List<String> args) {
  final write = args.contains('--write');
  final files = Directory('/workspace/jsxposedx/lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .where((f) => !f.path.contains('/lib/l10n/'))
      .where(
        (f) =>
            f.path.contains('/presentation/') ||
            f.path.contains('/common/pages/') ||
            f.path.contains('/common/widgets/'),
      )
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  final all = <String, String>{};
  var filesTouched = 0;
  var total = 0;
  for (final file in files) {
    var content = file.readAsStringSync();
    if (!RegExp(r'[\u4e00-\u9fff]').hasMatch(content)) continue;
    final unit = parseString(
      content: content,
      path: file.path,
      throwIfDiagnostics: false,
    ).unit;
    final v = V(file.path, content);
    unit.accept(v);
    if (v.edits.isEmpty) continue;
    all.addAll(v.wrapped);
    final sorted = [...v.edits]..sort((a, b) => b.start.compareTo(a.start));
    // Drop overlapping edits (keep the outermost start).
    var lastStart = 1 << 30;
    for (final e in sorted) {
      if (e.end > lastStart) continue;
      content = content.replaceRange(e.start, e.end, e.replacement);
      lastStart = e.start;
    }
    if (!content.contains("l10n/app_text.dart")) {
      final lines = content.split('\n');
      final li = lines.lastIndexWhere((l) => l.startsWith('import '));
      if (li >= 0) {
        lines.insert(li + 1, "import 'package:JsxposedX/l10n/app_text.dart';");
        content = lines.join('\n');
      }
    }
    filesTouched += 1;
    total += v.edits.length;
    if (write) file.writeAsStringSync(content);
  }
  File('/home/user/.capy/work/vi/ui_literals_to_translate.json')
      .writeAsStringSync(
        const JsonEncoder.withIndent(' ').convert(all),
      );
  stdout.writeln(
    'files=$filesTouched edits=$total unique=${all.length} write=$write',
  );
}
