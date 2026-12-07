import 'package:JsxposedX/features/ai/domain/models/ai_tool_definition.dart';

/// 内存/AI 分析扩展工具定义（dump、模块、ELF、IL2CPP、搜索、代码工作区）。
///
/// 与 `MemoryAiOverlayToolDefinitions` 分开维护，避免主文件继续膨胀；
/// 工具名同时被 handler 侧引用，新增工具必须两边同步（有单测兜底）。
class MemoryAnalysisToolDefinitions {
  MemoryAnalysisToolDefinitions._();

  static const List<String> _encodings = ['auto', 'utf8', 'hex', 'base64'];
  static const List<String> _writeEncodings = ['utf8', 'hex', 'base64'];
  static const List<String> _patternModes = ['text', 'hex', 'regex'];
  static const List<String> _searchScopes = ['all', 'module', 'range'];

  static final readProcMaps = AiToolDefinition(
    name: 'read_proc_maps',
    description:
        'Read /proc/<pid>/maps with file offset, device, inode, permissions and path for every mapping. Use this instead of guessing module bases from list_memory_regions.',
    parameters:
        (ToolParametersBuilder()
              ..addString(
                'pathFilter',
                'Only return mappings whose path contains this substring',
              )
              ..addBoolean(
                'readableOnly',
                'Only readable mappings (default false)',
              )
              ..addInteger('limit', 'Max rows, default 200'))
            .build(),
  );

  static final getModules = AiToolDefinition(
    name: 'get_modules',
    description:
        'Single source of truth for loaded modules: base, end, size, file size, inode, deleted flag and every mapped segment. Parses the on-disk ELF to get PT_LOAD layout when available.',
    parameters:
        (ToolParametersBuilder()
              ..addString('nameFilter', 'Filter by module name/path substring')
              ..addBoolean(
                'includeElf',
                'Parse ELF headers (default false; slower)',
              )
              ..addInteger('limit', 'Max modules, default 64'))
            .build(),
  );

  static final dumpModuleToFile = AiToolDefinition(
    name: 'dump_module_to_file',
    description:
        'Dump a whole module (all mappings of e.g. libil2cpp.so) to a file on the device, rebuilding the ELF file layout by offset (gaps zero-filled). This is the tool to use instead of read_memory for big dumps: bytes never enter the chat context.',
    parameters:
        (ToolParametersBuilder()
              ..addString(
                'moduleName',
                'Module name or path, e.g. libil2cpp.so',
                required: true,
              )
              ..addString(
                'outputPath',
                'Target path; empty = /sdcard/Download/JsxposedX/dumps/<name>_<ts>.bin',
              )
              ..addBoolean(
                'rebuildElfLayout',
                'Rebuild ELF layout from program headers (default true)',
              )
              ..addInteger('maxBytes', 'Optional byte cap (default 512 MB)'))
            .build(),
  );

  static final dumpMemoryRegionToFile = AiToolDefinition(
    name: 'dump_memory_region_to_file',
    description:
        'Dump an address range to a file on the device. Unmapped holes are zero-filled and unreadable pages are reported instead of failing the whole dump.',
    parameters:
        (ToolParametersBuilder()
              ..addString(
                'start',
                'Start address (hex or decimal)',
                required: true,
              )
              ..addString(
                'end',
                'End address, exclusive (hex or decimal)',
                required: true,
              )
              ..addString(
                'outputPath',
                'Target path; empty uses the default dump directory',
              )
              ..addString('label', 'File name hint when outputPath is empty')
              ..addInteger('maxBytes', 'Optional byte cap (default 512 MB)'))
            .build(),
  );

  static final readFile = AiToolDefinition(
    name: 'read_file',
    description:
        'Read bytes/text from a real file (root shell fallback for other apps). Supports offset and a hard maxBytes so large files never flood the context.',
    parameters:
        (ToolParametersBuilder()
              ..addString('path', 'Absolute file path', required: true)
              ..addInteger('offset', 'Byte offset, default 0')
              ..addInteger(
                'maxBytes',
                'Max bytes to read, default 65536, cap 8 MB',
              )
              ..addString(
                'encoding',
                'auto/utf8/hex/base64 (default auto)',
                enumValues: _encodings,
              ))
            .build(),
  );

  static final writeFile = AiToolDefinition(
    name: 'write_file',
    description:
        'Write a file on the device (root). Content can be utf8, hex or base64. Parent directories are created automatically.',
    parameters:
        (ToolParametersBuilder()
              ..addString('path', 'Absolute target path', required: true)
              ..addString('content', 'File content', required: true)
              ..addString(
                'encoding',
                'utf8/hex/base64 (default utf8)',
                enumValues: _writeEncodings,
              )
              ..addBoolean('append', 'Append instead of overwrite'))
            .build(),
  );

  static final listDir = AiToolDefinition(
    name: 'list_dir',
    description:
        'List a directory on the device with permissions, owner, size and link flag.',
    parameters:
        (ToolParametersBuilder()
              ..addString('path', 'Absolute directory path', required: true))
            .build(),
  );

  static final pullFileToHost = AiToolDefinition(
    name: 'pull_file_to_host',
    description:
        'Copy a device file to a user-accessible location (default /sdcard/Download/JsxposedX) and return the final path plus sha256. This is the "adb pull" equivalent for exports.',
    parameters:
        (ToolParametersBuilder()
              ..addString('path', 'Source path on the device', required: true)
              ..addString(
                'destination',
                'Explicit destination path or directory',
              )
              ..addBoolean(
                'overwrite',
                'Overwrite existing destination (default true)',
              ))
            .build(),
  );

  static final listOpenFiles = AiToolDefinition(
    name: 'list_open_files',
    description:
        'List /proc/<pid>/fd entries and their targets, including (deleted) files. Use it to find which fd holds global-metadata.dat or a replaced .so.',
    parameters:
        (ToolParametersBuilder()
              ..addString('filter', 'Only targets containing this substring'))
            .build(),
  );

  static final listThreads = AiToolDefinition(
    name: 'list_threads',
    description:
        'List threads of the target process with tid, name, state, cpu ticks, wchan and pending syscall.',
    parameters:
        (ToolParametersBuilder()
              ..addInteger('limit', 'Max threads, default 120'))
            .build(),
  );

  static final getElfHeader = AiToolDefinition(
    name: 'get_elf_header',
    description:
        'Parse the ELF header of a module (class, endianness, machine, entry, header offsets, section/program counts).',
    parameters:
        (ToolParametersBuilder()
              ..addString('module', 'Module name or path', required: true))
            .build(),
  );

  static final getElfSegments = AiToolDefinition(
    name: 'get_elf_segments',
    description:
        'Parse PT_* program headers and show how each maps into the process (absolute start/end, permissions).',
    parameters:
        (ToolParametersBuilder()
              ..addString('module', 'Module name or path', required: true))
            .build(),
  );

  static final getElfSections = AiToolDefinition(
    name: 'get_elf_sections',
    description:
        'Parse section headers with names, types, addresses, sizes and flags.',
    parameters:
        (ToolParametersBuilder()
              ..addString('module', 'Module name or path', required: true)
              ..addString('filter', 'Section name substring')
              ..addInteger('limit', 'Max sections, default 100'))
            .build(),
  );

  static final listExports = AiToolDefinition(
    name: 'list_exports',
    description:
        'List exported dynamic symbols with symbol value, absolute address and size. Use it to find il2cpp_* / JNI_OnLoad etc.',
    parameters:
        (ToolParametersBuilder()
              ..addString('module', 'Module name or path', required: true)
              ..addString('filter', 'Symbol name substring')
              ..addBoolean(
                'functionsOnly',
                'Only FUNC/IFUNC symbols (default false)',
              )
              ..addInteger('limit', 'Max symbols, default 200'))
            .build(),
  );

  static final listImports = AiToolDefinition(
    name: 'list_imports',
    description: 'List imported (undefined) dynamic symbols of a module.',
    parameters:
        (ToolParametersBuilder()
              ..addString('module', 'Module name or path', required: true)
              ..addString('filter', 'Symbol name substring')
              ..addInteger('limit', 'Max symbols, default 200'))
            .build(),
  );

  static final resolveSymbol = AiToolDefinition(
    name: 'resolve_symbol',
    description:
        'Resolve one symbol (exact first, then substring) to its RVA, absolute address and size.',
    parameters:
        (ToolParametersBuilder()
              ..addString('module', 'Module name or path', required: true)
              ..addString('symbol', 'Symbol name', required: true)
              ..addBoolean('exact', 'Require exact match (default true)'))
            .build(),
  );

  static final rvaToAddress = AiToolDefinition(
    name: 'rva_to_address',
    description:
        'Convert a module RVA/offset to an absolute runtime address (or file offset with toFileOffset).',
    parameters:
        (ToolParametersBuilder()
              ..addString('module', 'Module name or path', required: true)
              ..addString('rva', 'RVA/offset in hex or decimal', required: true)
              ..addBoolean(
                'toFileOffset',
                'Return the ELF file offset instead of the runtime address',
              ))
            .build(),
  );

  static final addressToRva = AiToolDefinition(
    name: 'address_to_rva',
    description: 'Convert an absolute runtime address to a module RVA.',
    parameters:
        (ToolParametersBuilder()
              ..addString('module', 'Module name or path', required: true)
              ..addString('address', 'Absolute address', required: true))
            .build(),
  );

  static final parseGlobalMetadata = AiToolDefinition(
    name: 'parse_global_metadata',
    description:
        'Parse a Unity IL2CPP global-metadata.dat (v27–v31): header, image/assembly lists, type/method/field/string-literal counts and warnings. Auto-detects well-known paths for the current package when path is omitted.',
    parameters:
        (ToolParametersBuilder()
              ..addString('path', 'global-metadata.dat path (optional)')
              ..addInteger('classLimit', 'Preview N classes, default 20'))
            .build(),
  );

  static final dumpIl2Cpp = AiToolDefinition(
    name: 'dump_il2cpp',
    description:
        'Il2CppDumper-style export: writes dump.cs, metadata.json, string_literals.json and classes.csv from global-metadata.dat. Finds Il2CppCodeRegistration in libil2cpp.so to fill real method RVAs (address = module base + RVA); pass resolveAddresses=false for metadata-only output.',
    parameters:
        (ToolParametersBuilder()
              ..addString('path', 'global-metadata.dat path (optional)')
              ..addString('module', 'IL2CPP module, default libil2cpp.so')
              ..addString(
                'outputDir',
                'Output directory; empty = /sdcard/Download/JsxposedX/il2cpp',
              )
              ..addBoolean(
                'includeMethods',
                'Include method lines in dump.cs (default true)',
              )
              ..addBoolean(
                'includeStringLiterals',
                'Export string_literals.json (default true)',
              )
              ..addBoolean(
                'resolveAddresses',
                'Locate Il2CppCodeRegistration for real method RVAs (default true)',
              ))
            .build(),
  );

  static final findIl2CppApi = AiToolDefinition(
    name: 'find_il2cpp_api',
    description:
        'Locate Il2CppCodeRegistration in libil2cpp.so automatically (Il2CppDumper algorithm: mscorlib.dll string → pointer chain → codeGenModules self-check) and report registration RVA, image count and per-module method counts.',
    parameters:
        (ToolParametersBuilder()
              ..addString('path', 'global-metadata.dat path (optional)')
              ..addString('module', 'IL2CPP module, default libil2cpp.so'))
            .build(),
  );

  static final getIl2CppMethodAddress = AiToolDefinition(
    name: 'get_il2cpp_method_address',
    description:
        'Resolve a method token to its real address using Il2CppCodeRegistration → codeGenModules → methodPointers. Returns RVA, absolute address (module base + RVA) and module name for each match.',
    parameters:
        (ToolParametersBuilder()
              ..addString(
                'className',
                'Class name (full or partial)',
                required: true,
              )
              ..addString('methodName', 'Method name filter (optional)')
              ..addString('path', 'global-metadata.dat path (optional)')
              ..addString('module', 'IL2CPP module, default libil2cpp.so')
              ..addInteger('limit', 'Max output lines, default 30'))
            .build(),
  );

  static final listIl2CppClasses = AiToolDefinition(
    name: 'list_il2cpp_classes',
    description:
        'List IL2CPP classes from metadata (name, namespace, token, method/field counts) with optional substring filter.',
    parameters:
        (ToolParametersBuilder()
              ..addString('path', 'global-metadata.dat path (optional)')
              ..addString('filter', 'Class name substring')
              ..addInteger('offset', 'Paging offset, default 0')
              ..addInteger('limit', 'Page size, default 50'))
            .build(),
  );

  static final listIl2CppMethods = AiToolDefinition(
    name: 'list_il2cpp_methods',
    description:
        'List IL2CPP methods of one class (or filtered by method name), including token, parameter count and slot.',
    parameters:
        (ToolParametersBuilder()
              ..addString('path', 'global-metadata.dat path (optional)')
              ..addString('className', 'Class name or ClassName with namespace')
              ..addString('filter', 'Method name substring')
              ..addInteger('limit', 'Max rows, default 100'))
            .build(),
  );

  static final scanStringLiterals = AiToolDefinition(
    name: 'scan_string_literals',
    description:
        'Search C# string literals inside global-metadata.dat and return value plus metadata data offset. Much smaller and more useful than dumping raw metadata bytes.',
    parameters:
        (ToolParametersBuilder()
              ..addString('path', 'global-metadata.dat path (optional)')
              ..addString('filter', 'Substring filter (empty = all)')
              ..addInteger('limit', 'Max results, default 100'))
            .build(),
  );

  static final hexDump = AiToolDefinition(
    name: 'hex_dump',
    description:
        'Hexdump memory at an address: address column + hex bytes + ASCII, paged. Use page to continue.',
    parameters:
        (ToolParametersBuilder()
              ..addString('address', 'Start address', required: true)
              ..addInteger('length', 'Bytes per page, default 256, cap 4096')
              ..addInteger('page', 'Page index, default 0'))
            .build(),
  );

  static final getMemoryRegionPerms = AiToolDefinition(
    name: 'get_memory_region_perms',
    description:
        'Show the mapping (permissions, path, offset) that contains an address and whether it is writable/executable.',
    parameters:
        (ToolParametersBuilder()
              ..addString('address', 'Address to check', required: true))
            .build(),
  );

  static final searchStringPattern = AiToolDefinition(
    name: 'search_string_pattern',
    description:
        'Scan readable memory for a text/hex/regex pattern without creating a search session. Returns hit addresses with region info.',
    parameters:
        (ToolParametersBuilder()
              ..addString(
                'pattern',
                'Pattern text, hex bytes (?? wildcards) or regex',
                required: true,
              )
              ..addString(
                'mode',
                'text/hex/regex (default text)',
                enumValues: _patternModes,
              )
              ..addString(
                'scope',
                'all/module/range (default all)',
                enumValues: _searchScopes,
              )
              ..addString('module', 'Module name when scope=module')
              ..addString('start', 'Range start when scope=range')
              ..addString('end', 'Range end when scope=range')
              ..addBoolean(
                'caseInsensitive',
                'Case-insensitive text match (default false)',
              )
              ..addInteger('maxResults', 'Max hits, default 100')
              ..addInteger(
                'maxScanBytes',
                'Scan budget in bytes, default 256 MB',
              ))
            .build(),
  );

  static final searchPointerTo = AiToolDefinition(
    name: 'search_pointer_to',
    description:
        'Find every pointer-sized value equal to the target address (aligned results), i.e. who references this address.',
    parameters:
        (ToolParametersBuilder()
              ..addString('address', 'Target address', required: true)
              ..addInteger('pointerSize', '4 or 8 (default 8)')
              ..addInteger('maxResults', 'Max hits, default 100')
              ..addInteger('maxScanBytes', 'Scan budget, default 256 MB'))
            .build(),
  );

  static final scanUnicodeStrings = AiToolDefinition(
    name: 'scan_unicode_strings',
    description:
        'Scan readable memory for UTF-16LE strings (Unity mmString/l10n) with a minimum length.',
    parameters:
        (ToolParametersBuilder()
              ..addInteger('minLength', 'Minimum characters, default 6')
              ..addInteger('maxResults', 'Max strings, default 100')
              ..addInteger('maxScanBytes', 'Scan budget, default 128 MB'))
            .build(),
  );

  static final snapshotRegion = AiToolDefinition(
    name: 'snapshot_region',
    description:
        'Snapshot a memory range in-process so it can be diffed later (unknown-value scanning for structs).',
    parameters:
        (ToolParametersBuilder()
              ..addString('address', 'Start address', required: true)
              ..addInteger('length', 'Length in bytes, default 4096, cap 16 MB')
              ..addString('label', 'Optional label'))
            .build(),
  );

  static final diffSnapshot = AiToolDefinition(
    name: 'diff_snapshot',
    description:
        'Diff a previous snapshot against current memory and report changed byte ranges with before/after values.',
    parameters:
        (ToolParametersBuilder()
              ..addString(
                'snapshotId',
                'Id returned by snapshot_region',
                required: true,
              )
              ..addInteger('maxResults', 'Max changed ranges, default 64'))
            .build(),
  );

  static final getBreakpointHitContext = AiToolDefinition(
    name: 'get_breakpoint_hit_context',
    description:
        'Explain one breakpoint hit: hit time, thread, access type, old/new value, PC, module+offset, instruction text, disassembly around PC and thread state. Registers/backtrace stay unavailable without a native ptrace extension (reported explicitly).',
    parameters:
        (ToolParametersBuilder()
              ..addString(
                'hitId',
                'Hit id "<breakpointId>:<timestampMillis>"; omit to use breakpointId',
              )
              ..addString(
                'breakpointId',
                'Breakpoint id; latest hit is used when hitId is empty',
              )
              ..addInteger(
                'disassemblyBefore',
                'Instructions before PC, default 4',
              )
              ..addInteger(
                'disassemblyAfter',
                'Instructions after PC, default 6',
              ))
            .build(),
  );

  static final codeWorkspaceList = AiToolDefinition(
    name: 'code_workspace_list',
    description:
        'List source files in the AI code workspace (C#, C++, Java, Rust and more). The workspace lives under the app directory and is editable by AI.',
    parameters:
        (ToolParametersBuilder()..addString('subdir', 'Optional subdirectory'))
            .build(),
  );

  static final codeWorkspaceRead = AiToolDefinition(
    name: 'code_workspace_read',
    description:
        'Read a workspace file with line numbers. Use lineOffset/lineLimit for big files.',
    parameters:
        (ToolParametersBuilder()
              ..addString('path', 'Workspace-relative path', required: true)
              ..addInteger('lineOffset', 'First line (1-based)')
              ..addInteger('lineLimit', 'Max lines, default 400'))
            .build(),
  );

  static final codeWorkspaceWrite = AiToolDefinition(
    name: 'code_workspace_write',
    description:
        'Create or overwrite a workspace source file (C#, C++, Java, Rust, ...). Parent directories are created automatically.',
    parameters:
        (ToolParametersBuilder()
              ..addString('path', 'Workspace-relative path', required: true)
              ..addString('content', 'Full file content', required: true)
              ..addBoolean('createOnly', 'Fail if the file already exists'))
            .build(),
  );

  static final codeWorkspacePatch = AiToolDefinition(
    name: 'code_workspace_patch',
    description:
        'Replace an exact text fragment in a workspace file. Fails when the fragment matches multiple places unless occurrence or replaceAll is given.',
    parameters:
        (ToolParametersBuilder()
              ..addString('path', 'Workspace-relative path', required: true)
              ..addString('oldText', 'Exact text to replace', required: true)
              ..addString('newText', 'Replacement text', required: true)
              ..addBoolean('replaceAll', 'Replace every occurrence')
              ..addInteger('occurrence', '1-based occurrence index'))
            .build(),
  );

  static final codeWorkspaceDelete = AiToolDefinition(
    name: 'code_workspace_delete',
    description: 'Delete a workspace file.',
    parameters:
        (ToolParametersBuilder()
              ..addString('path', 'Workspace-relative path', required: true))
            .build(),
  );

  static final codeWorkspaceExport = AiToolDefinition(
    name: 'code_workspace_export',
    description:
        'Export a workspace file to a user-accessible path (default /sdcard/Download/JsxposedX/code/<name>).',
    parameters:
        (ToolParametersBuilder()
              ..addString('path', 'Workspace-relative path', required: true)
              ..addString(
                'destination',
                'Explicit file or directory destination',
              ))
            .build(),
  );

  static final List<AiToolDefinition> all = [
    readProcMaps,
    getModules,
    dumpModuleToFile,
    dumpMemoryRegionToFile,
    readFile,
    writeFile,
    listDir,
    pullFileToHost,
    listOpenFiles,
    listThreads,
    getElfHeader,
    getElfSegments,
    getElfSections,
    listExports,
    listImports,
    resolveSymbol,
    rvaToAddress,
    addressToRva,
    parseGlobalMetadata,
    dumpIl2Cpp,
    findIl2CppApi,
    getIl2CppMethodAddress,
    listIl2CppClasses,
    listIl2CppMethods,
    scanStringLiterals,
    hexDump,
    getMemoryRegionPerms,
    searchStringPattern,
    searchPointerTo,
    scanUnicodeStrings,
    snapshotRegion,
    diffSnapshot,
    getBreakpointHitContext,
    codeWorkspaceList,
    codeWorkspaceRead,
    codeWorkspaceWrite,
    codeWorkspacePatch,
    codeWorkspaceDelete,
    codeWorkspaceExport,
  ];
}
