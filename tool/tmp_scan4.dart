import 'dart:convert';
import 'dart:io';
import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

class V extends RecursiveAstVisitor<void> {
  V(this.file, this.out);
  final String file; final List<Map<String,Object?>> out;
  @override
  void visitSimpleStringLiteral(SimpleStringLiteral node) {
    final v=node.value;
    if (RegExp(r'[\u4e00-\u9fff]').hasMatch(v)) {
      final p=node.parent;
      var wrapped=false;
      if (p is ArgumentList) {
        final gp=p.parent;
        if (gp is MethodInvocation && (gp.methodName.name=='tr'||gp.methodName.name=='appText'||gp.methodName.name=='trZh')) wrapped=true;
      }
      if (!wrapped) {
        String kind = p==null?'':p.runtimeType.toString();
        if (p is NamedExpression) kind='named:${p.name.label.name}';
        if (p is ArgumentList) {
          final gp=p.parent;
          if (gp is InstanceCreationExpression) kind='ctor:${gp.constructorName.type.name.lexeme}';
          else if (gp is MethodInvocation) kind='call:${gp.methodName.name}';
        }
        out.add({'file':file,'kind':kind,'value':v.length>80?'${v.substring(0,80)}…':v,'offset':node.offset});
      }
    }
    super.visitSimpleStringLiteral(node);
  }
}
void main(args){
  final files=Directory('/workspace/jsxposedx/lib').listSync(recursive:true).whereType<File>()
    .where((f)=>f.path.endsWith('.dart')).where((f)=>!f.path.contains('/l10n/')).toList();
  final out=<Map<String,Object?>>[];
  final perFile=<String,int>{};
  for (final f in files){
    final c=f.readAsStringSync();
    if(!RegExp(r'[\u4e00-\u9fff]').hasMatch(c)) continue;
    final unit=parseString(content:c,path:f.path,throwIfDiagnostics:false).unit;
    final v=V(f.path,out);
    unit.accept(v);
    final n=out.where((e)=>e['file']==f.path).length;
    if(n>0) perFile[f.path.replaceFirst('/workspace/jsxposedx/lib/','')]=n;
  }
  File('/home/user/.capy/work/vi/remaining_cjk.json').writeAsStringSync(const JsonEncoder.withIndent(' ').convert(out));
  print('total remaining: ${out.length}');
  final ui=out.where((e)=>(e['file'] as String).contains('/presentation/')||(e['file'] as String).contains('/common/pages/')||(e['file'] as String).contains('/common/widgets/')).length;
  print('in UI dirs: $ui');
  final sorted=perFile.entries.toList()..sort((a,b)=>b.value.compareTo(a.value));
  print(sorted.take(12).toList());
}
