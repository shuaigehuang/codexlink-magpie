import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'models.dart';

class ThreadCache {
  ThreadCache({Future<Directory> Function()? directoryProvider})
    : _directoryProvider = directoryProvider ?? getApplicationSupportDirectory;

  static const int _maxItems = 60;
  static const Duration _maxAge = Duration(days: 14);
  static const Duration _writeDelay = Duration(milliseconds: 800);

  final Future<Directory> Function() _directoryProvider;
  final Map<String, ThreadDetail> _memory = <String, ThreadDetail>{};
  final Map<String, Timer> _writeTimers = <String, Timer>{};
  Directory? _directory;

  Future<ThreadDetail?> read(String threadId) async {
    final memory = _memory[threadId];
    if (memory != null) {
      return memory;
    }
    try {
      final file = await _fileFor(threadId);
      if (!await file.exists()) {
        return null;
      }
      final modified = await file.lastModified();
      if (DateTime.now().difference(modified) > _maxAge) {
        await file.delete();
        return null;
      }
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map) {
        return null;
      }
      final detail = ThreadDetail.fromJson(
        decoded.map((key, value) => MapEntry(key.toString(), value)),
      );
      final trimmed = _trim(detail);
      _memory[threadId] = trimmed;
      return trimmed;
    } catch (_) {
      return null;
    }
  }

  void write(ThreadDetail detail) {
    final threadId = detail.thread.id;
    if (threadId.isEmpty) {
      return;
    }
    final trimmed = _trim(detail);
    _memory[threadId] = trimmed;
    _writeTimers.remove(threadId)?.cancel();
    _writeTimers[threadId] = Timer(_writeDelay, () {
      _writeTimers.remove(threadId);
      unawaited(_writeFile(threadId, trimmed));
    });
  }

  Future<void> _writeFile(String threadId, ThreadDetail detail) async {
    try {
      final file = await _fileFor(threadId);
      final temp = File('${file.path}.tmp');
      await temp.writeAsString(jsonEncode(detail.toJson()), flush: true);
      if (await file.exists()) {
        await file.delete();
      }
      await temp.rename(file.path);
    } catch (_) {
      // Cache writes are best effort and must never block the conversation.
    }
  }

  ThreadDetail _trim(ThreadDetail detail) {
    if (detail.items.length <= _maxItems) {
      return detail;
    }
    return ThreadDetail(
      thread: detail.thread,
      items: detail.items.sublist(detail.items.length - _maxItems),
      turns: detail.turns,
      latestTimestamp: detail.latestTimestamp,
      active: detail.active,
      hasMore: true,
      olderCursor: detail.olderCursor,
    );
  }

  Future<File> _fileFor(String threadId) async {
    final root = await _rootDirectory();
    final name = base64Url.encode(utf8.encode(threadId)).replaceAll('=', '');
    return File('${root.path}${Platform.pathSeparator}$name.json');
  }

  Future<Directory> _rootDirectory() async {
    final cached = _directory;
    if (cached != null) {
      return cached;
    }
    final base = await _directoryProvider();
    final directory = Directory(
      '${base.path}${Platform.pathSeparator}thread_cache',
    );
    await directory.create(recursive: true);
    _directory = directory;
    return directory;
  }
}
