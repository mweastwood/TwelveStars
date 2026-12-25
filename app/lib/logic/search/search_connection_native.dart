import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'search_connection_stub.dart' show computeGzipFingerprint;

Future<Directory> _resolveCacheDir() async {
  if (Platform.environment.containsKey('FLUTTER_TEST')) {
    return Directory.systemTemp;
  }
  try {
    return await getApplicationSupportDirectory();
  } catch (_) {
    try {
      return await getApplicationDocumentsDirectory();
    } catch (_) {
      return Directory.systemTemp;
    }
  }
}

/// Loads `assets/search_index.db.gz`, decompresses once per fingerprint into
/// local storage, removes stale older versions, and opens via Drift NativeDatabase.
Future<QueryExecutor> openSearchDatabaseConnection(String assetPath) async {
  final byteData = await rootBundle.load(assetPath);
  final gzBytes = byteData.buffer.asUint8List(
    byteData.offsetInBytes,
    byteData.lengthInBytes,
  );
  if (gzBytes.length < 2 || gzBytes[0] != 0x1f || gzBytes[1] != 0x8b) {
    throw const FormatException('Invalid gzip header for search index asset.');
  }

  final fingerprint = computeGzipFingerprint(gzBytes);
  final cacheDir = await _resolveCacheDir();
  final dbFile = File(p.join(cacheDir.path, 'search_index_$fingerprint.db'));

  if (!dbFile.existsSync() || dbFile.lengthSync() == 0) {
    final decoded = gzip.decode(gzBytes);
    final tmpFile = File('${dbFile.path}.tmp.$pid');
    tmpFile.writeAsBytesSync(decoded, flush: true);
    if (dbFile.existsSync()) {
      dbFile.deleteSync();
    }
    tmpFile.renameSync(dbFile.path);

    // Clean up older versioned search index files
    try {
      for (final entity in cacheDir.listSync()) {
        if (entity is File) {
          final name = p.basename(entity.path);
          if (name.startsWith('search_index_') &&
              name.endsWith('.db') &&
              entity.path != dbFile.path) {
            entity.deleteSync();
          }
        }
      }
    } catch (_) {
      // Best-effort cleanup only
    }
  }

  return NativeDatabase(dbFile);
}
