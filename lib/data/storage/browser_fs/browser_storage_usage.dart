/// How much the browser stores for Neiroha.
class BrowserStorageUsage {
  const BrowserStorageUsage({
    required this.fileBytes,
    required this.fileCount,
    this.originUsage,
    this.originQuota,
    this.persisted = false,
  });

  /// Bytes held in Neiroha's virtual file system.
  final int fileBytes;
  final int fileCount;

  /// The browser's estimate for the whole site, including the database.
  final int? originUsage;
  final int? originQuota;

  /// Whether the browser promised not to evict the site's data.
  final bool persisted;
}
