class StudentMatchingColumns {
  const StudentMatchingColumns({
    required this.leftItems,
    required this.rightOptions,
  });

  final List<String> leftItems;
  final List<String> rightOptions;

  bool get isEmpty {
    return leftItems.isEmpty || rightOptions.isEmpty;
  }

  bool get isNotEmpty => !isEmpty;
}
