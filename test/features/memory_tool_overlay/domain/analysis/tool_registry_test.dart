import 'dart:typed_data';

import 'package:JsxposedX/features/memory_tool_overlay/domain/analysis/memory_analysis_tool_definitions.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/memory_ai_overlay_tool_definitions.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/memory_ai_overlay_tool_handlers.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/repositories/memory_action_repository.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/repositories/memory_pointer_action_repository.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/repositories/memory_pointer_auto_chase_action_repository.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/repositories/memory_pointer_auto_chase_query_repository.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/repositories/memory_pointer_query_repository.dart';
import 'package:JsxposedX/features/memory_tool_overlay/domain/repositories/memory_query_repository.dart';
import 'package:JsxposedX/features/memory_tool_overlay/presentation/models/memory_tool_entry_kind.dart';
import 'package:JsxposedX/features/memory_tool_overlay/presentation/providers/memory_tool_instruction_history_provider.dart';
import 'package:JsxposedX/features/memory_tool_overlay/presentation/states/memory_tool_value_history_state.dart';
import 'package:JsxposedX/generated/memory_tool.g.dart';
import 'package:flutter_test/flutter_test.dart';

class _Stub {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubQuery extends _Stub implements MemoryQueryRepository {}

class _StubAction extends _Stub implements MemoryActionRepository {}

class _StubPointerQuery extends _Stub implements MemoryPointerQueryRepository {}

class _StubPointerAction extends _Stub
    implements MemoryPointerActionRepository {}

class _StubAutoChaseQuery extends _Stub
    implements MemoryPointerAutoChaseQueryRepository {}

class _StubAutoChaseAction extends _Stub
    implements MemoryPointerAutoChaseActionRepository {}

void main() {
  test('每个工具定义都有对应 handler，且名字唯一', () {
    final context = MemoryAiOverlayToolRuntimeContext(
      processInfo: ProcessInfo(
        pid: 4242,
        packageName: 'com.example.game',
        name: 'game',
      ),
      isZh: true,
      memoryQueryRepository: _StubQuery(),
      memoryActionRepository: _StubAction(),
      memoryPointerQueryRepository: _StubPointerQuery(),
      memoryPointerActionRepository: _StubPointerAction(),
      memoryPointerAutoChaseQueryRepository: _StubAutoChaseQuery(),
      memoryPointerAutoChaseActionRepository: _StubAutoChaseAction(),
      listSavedItems: () => const [],
      saveSavedItem:
          ({
            required pid,
            required result,
            preview,
            required isFrozen,
            required entryKind,
            instructionText,
          }) {},
      saveSavedItems:
          ({
            required pid,
            required results,
            previewsByAddress = const <int, MemoryValuePreview>{},
            frozenAddresses = const <int>{},
            entryKindsByAddress = const <int, MemoryToolEntryKind>{},
            instructionTextsByAddress = const <int, String>{},
          }) {},
      removeSavedItems: ({required pid, required addresses}) {},
      clearSavedItems: (_) {},
      listValueHistoryEntries: () =>
          const <int, MemoryToolValueHistoryEntryState>{},
      listInstructionHistoryEntries: () =>
          const <int, MemoryToolInstructionHistoryEntry>{},
      writeMemoryValueAction: ({required request, previousPreview}) async {},
      writeMemoryValuesAction:
          ({required requests, required previousPreviews}) async {},
      patchMemoryInstructionAction: ({required request}) async =>
          MemoryInstructionPatchResult(
            address: 0,
            architecture: 'arm64',
            instructionSize: 4,
            beforeBytes: Uint8List(0),
            afterBytes: Uint8List(0),
            instructionText: 'nop',
          ),
      setMemoryFreezeAction: ({required request}) async {},
      setMemoryFreezesAction: ({required requests}) async {},
      restorePreviousValuesAction:
          ({required addresses, required littleEndian}) async => 0,
      recordInstructionHistory:
          ({
            required pid,
            required address,
            required previousBytes,
            required previousDisplayValue,
          }) {},
      invalidateSavedItemLivePreviews: () {},
      requestUserChoice:
          ({
            required toolName,
            required title,
            required description,
            required options,
            cancelLabel,
          }) async => '',
    );

    final handlerNames = buildMemoryAiOverlayToolHandlers(
      context: context,
    ).map((handler) => handler.toolName).toList();
    final definitionNames = MemoryAiOverlayToolDefinitions.all
        .map((definition) => definition.name)
        .toList();

    expect(
      definitionNames.toSet().length,
      definitionNames.length,
      reason: '工具定义出现重名',
    );
    expect(
      handlerNames.toSet().length,
      handlerNames.length,
      reason: 'handler 出现重名',
    );
    for (final name in definitionNames) {
      expect(handlerNames, contains(name), reason: '缺少 handler: $name');
    }
    // handler 可以多于定义（例如兼容旧名字），但不能少。
    expect(handlerNames.length, greaterThanOrEqualTo(definitionNames.length));

    // 新增的分析工具必须全部注册。
    for (final definition in MemoryAnalysisToolDefinitions.all) {
      expect(handlerNames, contains(definition.name));
    }
    expect(
      MemoryAnalysisToolDefinitions.all.map((d) => d.name),
      containsAll([
        'dump_module_to_file',
        'dump_memory_region_to_file',
        'pull_file_to_host',
        'get_modules',
        'get_breakpoint_hit_context',
        'parse_global_metadata',
        'scan_string_literals',
        'code_workspace_write',
        'code_workspace_patch',
      ]),
    );
  });

  test('新增工具的参数 schema 完整', () {
    for (final definition in MemoryAnalysisToolDefinitions.all) {
      final parameters = definition.parameters;
      expect(definition.name, isNotEmpty);
      expect(definition.description, isNotEmpty);
      expect(parameters['type'], 'object');
      expect(parameters['properties'], isA<Map>());
      expect(parameters['required'], isA<List>());
      final required = parameters['required'] as List;
      final properties = parameters['properties'] as Map;
      for (final item in required) {
        expect(properties.containsKey(item), isTrue, reason: item as String);
      }
    }
  });
}
