import 'package:equatable/equatable.dart';

class ParsedIngredient extends Equatable {
  final double? quantity;
  final String? unit;
  final String name;
  final String? preparationNote;
  final String rawLine;
  final double? quantityMax; // for ranges

  const ParsedIngredient({
    this.quantity,
    this.unit,
    required this.name,
    this.preparationNote,
    required this.rawLine,
    this.quantityMax,
  });

  bool get isRange => quantityMax != null && quantityMax != quantity;

  @override
  List<Object?> get props => [
    quantity,
    unit,
    name,
    preparationNote,
    rawLine,
    quantityMax,
  ];
}
