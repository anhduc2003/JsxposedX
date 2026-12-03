import 'dart:convert';
import 'dart:io';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

class V extends RecursiveAstVisitor<void> {
  V(this.file, this.content, this.out);
  final String file; final String content; final List<Map<String,Object?>> out;
  static const uiNames = {
    'label','labelText','hintText','hint','title','subtitle','tooltip','message',
    'content','text','description','helperText','errorText','semanticLabel',
    'confirmText','cancelText','header','caption','placeholder','snackBar','value',
  };
  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    final v=node.value;
    if (!RegExp(r'[\u4e00-\u9fff]').hasMatch(v)) { super.visitSimpleStringLiteral(node); return; }
    final parent=node.parent;
    String kind='other';
    if (parent is ArgumentList) {
      final gp=parent.parent;
      if (gp is InstanceCreationExpression) kind='ctor:${gp.constructorName.type.name.lexeme}';
      else if (gp is MethodInvocation) kind='call:${gp.methodName.name}';
      else kind='arglist';
    } else if (parent is NamedExpression) {
      kind='named:${parent.name.label.name}';
    } else if (parent is ListLiteral) kind='list';
    else if (parent is VariableDeclaration) kind='var';
    else if (parent is BinaryExpression) kind='binary';
    else if (parent is MapLiteralEntry) kind='map';
    else if (parent is AssignmentExpression) kind='assign';
    else if (parent is ConditionalExpression) kind='cond';
    out.add({'file':file,'kind':kind,'value':v,'line':node.offsetLine});
    super.visitSimpleStringLiteral(node);
  }
}
extension on SimpleStringLiteral { int get offsetLine => 0; }

void main(args) {
  final files=Directory('/workspace/jsxposedx/lib').listSync(recursive:true).whereType<File>()
    .where((f)=>f.path.endsWith('.dart')).where((f)=>!f.path.contains('/l10n/')).toList();
  final out=<Map<String,Object?>>[];
  for (final f in files) {
    final c=f.readAsStringSync();
    if(!RegExp(r'[\u4e00-\u9fff]').hasMatch(c)) continue;
    if(!(f.path.contains('/presentation/')||f.path.contains('/common/pages/')||f.path.contains('/common/widgets/'))) continue;
    final unit=parseString(content:c,path:f.path,throwIfDiagnostics:false).unit;
    unit.accept(V(f.path,c,out));
  }
  File('/home/user/.capy/work/vi/ui_literals.json').writeAsStringSync(const JsonEncoder.withIndent(' ').convert(out));
  final uniq=out.map((e)=>e['value']).toSet();
  print('literals=${out.length} unique=${uniq.length}');
  final byKind=<String,int>{};
  for(final e in out){ byKind.update(e['kind'] as String,(v)=>v+1,ifAbsent:()=>1); }
  final sorted=byKind.entries.toList()..sort((a,b)=>b.value.compareTo(a.value));
  print(sorted.take(20).toList());
}
