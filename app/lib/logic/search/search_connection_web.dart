import 'package:archive/archive.dart';
import 'package:drift/drift.dart';
import 'package:drift/wasm.dart';
import 'package:flutter/services.dart';

import 'search_connection_stub.dart' show computeGzipFingerprint;

/// Loads `assets/search_index.db.gz` on Web, decompresses in pure Dart via
/// `archive`, and opens it inside `WasmDatabase` keyed by version fingerprint.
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
  final result = await WasmDatabase.open(
    databaseName: 'search_index_$fingerprint',
    sqlite3Uri: Uri.parse('sqlite3.wasm'),
    driftWorkerUri: Uri.parse('drift_worker.js'),
    initializeDatabase: () async {
      final decoded = const GZipDecoder().decodeBytes(gzBytes);
      return Uint8List.fromList(decoded);
    },
  );
  return result.resolvedExecutor;
}
