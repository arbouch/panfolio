class GroceryMerger {
  String normalize(String s) {
    s = s.toLowerCase();
    s = s.replaceAll(RegExp(r'[^a-z\s]'), ' ');
    s = s.replaceAll('scallions', 'green onions');
    s = s.replaceAll('spring onions', 'green onions');
    s = s.replaceAll(RegExp(r'\bs\b'), '');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    return s;
  }

  List<MergedItem> merge(List<GroceryInput> items) {
    final map = <String, MergedItem>{};
    for (final item in items) {
      final key = '${normalize(item.name)}|${(item.unit ?? '').toLowerCase()}';
      if (map.containsKey(key)) {
        final existing = map[key]!;
        map[key] = existing.copyWith(
          quantity: (existing.quantity ?? 0) + (item.quantity ?? 0),
          sources: {...existing.sources, item.source},
        );
      } else {
        map[key] = MergedItem(
          name: item.name,
          normalizedName: normalize(item.name),
          unit: item.unit,
          quantity: item.quantity,
          sources: {item.source},
        );
      }
    }
    return map.values.toList();
  }
}

class GroceryInput {
  final String name;
  final String? unit;
  final double? quantity;
  final String source;
  GroceryInput({
    required this.name,
    this.unit,
    this.quantity,
    required this.source,
  });
}

class MergedItem {
  final String name;
  final String normalizedName;
  final String? unit;
  final double? quantity;
  final Set<String> sources;
  MergedItem({
    required this.name,
    required this.normalizedName,
    this.unit,
    this.quantity,
    required this.sources,
  });

  MergedItem copyWith({double? quantity, Set<String>? sources}) {
    return MergedItem(
      name: name,
      normalizedName: normalizedName,
      unit: unit,
      quantity: quantity ?? this.quantity,
      sources: sources ?? this.sources,
    );
  }
}
