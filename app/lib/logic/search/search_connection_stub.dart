import 'package:drift/drift.dart';

/// Opens the prebuilt read-only search & thematic FTS5 SQLite database.
Future<QueryExecutor> openSearchDatabaseConnection(String assetPath) {
  throw UnsupportedError('Search database is not supported on this platform.');
}

/// Computes an O(1) fingerprint from a gzip stream's 8-byte trailer (CRC32 + ISIZE)
/// combined with the compressed byte length.
String computeGzipFingerprint(Uint8List gzBytes) {
  if (gzBytes.length < 10) {
    return 'len_${gzBytes.length}';
  }
  final trailer = gzBytes.sublist(gzBytes.length - 8);
  final hex = trailer.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${gzBytes.length}_$hex';
}
