enum FolderSource { created, collected }

/// The privacy and built-in flags occupy different bits. Preserve all remaining
/// bits in the source model, including unknown future flags.
extension type FolderAccess(int attributes) {
  bool get isDefault => (attributes & 2) == 0;
  bool get isPublic => (attributes & 1) == 0;
  bool isFull(int size) => size >= (isDefault ? 50000 : 1000);
}
