import 'models/fridge_item.dart';

/// "Dairy", "Household".
String categoryLabel(FridgeCategory c) =>
    c.name[0].toUpperCase() + c.name.substring(1);

/// "Fridge", "Freezer", "Pantry".
String locationLabel(StorageLocation l) =>
    l.name[0].toUpperCase() + l.name.substring(1);

String statusLabel(StockStatus s) => switch (s) {
  StockStatus.inStock => 'In stock',
  StockStatus.low => 'Running low',
  StockStatus.outOfStock => 'Out',
};

/// "2 L", "6 eggs", or null for a plain single item.
String? amountLabel(FridgeItem item) {
  final q = item.quantity;
  final number = q == q.roundToDouble() ? q.toInt().toString() : '$q';
  final unit = item.unit.trim();
  final plain = unit.isEmpty || unit == 'units' || unit == 'pcs';
  if (plain) return q == 1 ? null : number;
  return '$number $unit';
}

/// "Running low · 2 L · Dairy".
String fridgeItemSummary(FridgeItem item) => [
  if (item.status != StockStatus.inStock) statusLabel(item.status),
  ?amountLabel(item),
  categoryLabel(item.category),
].join(' · ');
