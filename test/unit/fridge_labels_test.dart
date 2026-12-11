import 'package:flutter_app/features/fridge/fridge_labels.dart';
import 'package:flutter_app/features/fridge/models/fridge_item.dart';
import 'package:flutter_test/flutter_test.dart';

FridgeItem item({
  double quantity = 1,
  String unit = 'units',
  StockStatus status = StockStatus.inStock,
}) => FridgeItem(
  id: 'x',
  name: 'Milk',
  category: FridgeCategory.dairy,
  quantity: quantity,
  unit: unit,
  status: status,
  houseId: 'h',
);

void main() {
  test('amounts hide the default single unit', () {
    expect(amountLabel(item()), isNull);
    expect(amountLabel(item(quantity: 6, unit: 'pcs')), '6');
    expect(amountLabel(item(quantity: 2, unit: 'L')), '2 L');
    expect(amountLabel(item(quantity: 1.5, unit: 'kg')), '1.5 kg');
  });

  test('summary leads with stock only when it matters', () {
    expect(fridgeItemSummary(item()), 'Dairy');
    expect(
      fridgeItemSummary(item(quantity: 2, unit: 'L', status: StockStatus.low)),
      'Running low · 2 L · Dairy',
    );
  });
}
