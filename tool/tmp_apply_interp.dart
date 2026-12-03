// Temporary codemod (not committed): rewrites interpolated zh/en ternaries into
// sessionText(..., vi: ...) calls.
import 'dart:convert';
import 'dart:io';

void main(List<String> args) {
  final write = args.contains('--write');
  final sites =
      jsonDecode(File('/home/user/.capy/work/vi/interp_sites.json').readAsStringSync())
          as List<dynamic>;
  final map = <String, String>{};
  for (final n in [1, 2]) {
    final src = jsonDecode(
      File('/home/user/.capy/work/vi/interp_src_part$n.json').readAsStringSync(),
    ) as List<dynamic>;
    final out = jsonDecode(
      File('/home/user/.capy/work/vi/interp_part$n.out.json').readAsStringSync(),
    ) as List<dynamic>;
    for (var i = 0; i < src.length; i++) {
      map[(src[i] as Map)['zh'] as String] = (out[i] as Map)['vi'] as String;
    }
  }
  final byFile = <String, List<Map<String, dynamic>>>{};
  for (final raw in sites) {
    final site = raw as Map<String, dynamic>;
    if (!map.containsKey(site['zh'])) continue;
    byFile.putIfAbsent(site['file'] as String, () => []).add(site);
  }
  var files = 0;
  var edits = 0;
  var missing = 0;
  for (final entry in byFile.entries) {
    final path = '/workspace/jsxposedx/lib/${entry.key}';
    var content = File(path).readAsStringSync();
    final sorted = [...entry.value]..sort((a, b) => (b['start'] as int).compareTo(a['start'] as int));
    for (final site in sorted) {
      final vi = map[site['zh']];
      if (vi == null) {
        missing++;
        continue;
      }
      final replacement =
          'sessionText(${site['cond']}, ${site['zh']}, ${site['en']}, vi: $vi)';
      content = content.replaceRange(
        site['start'] as int,
        site['end'] as int,
        replacement,
      );
      edits++;
    }
    if (!content.contains("l10n/app_text.dart")) {
      final lines = content.split('\n');
      final li = lines.lastIndexWhere((l) => l.startsWith('import '));
      if (li >= 0) {
        lines.insert(li + 1, "import 'package:JsxposedX/l10n/app_text.dart';");
        content = lines.join('\n');
      }
    }
    files++;
    if (write) File(path).writeAsStringSync(content);
  }
  stdout.writeln('files=$files edits=$edits missing=$missing write=$write total=${sites.length}');
}
