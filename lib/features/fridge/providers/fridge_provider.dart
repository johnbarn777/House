import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/houses_provider.dart';
import '../models/fridge_item.dart';
import '../repositories/fridge_repository.dart';
import '../../../core/providers/firebase_providers.dart';

final fridgeRepositoryProvider = Provider<FridgeRepository>((ref) {
  return FridgeRepository(firestore: ref.watch(firestoreProvider));
});

final fridgeItemsProvider = StreamProvider.autoDispose<List<FridgeItem>>((ref) {
  final houseId = ref.watch(currentHouseIdProvider);
  if (houseId == null) return Stream.value([]);

  final repository = ref.watch(fridgeRepositoryProvider);
  return repository.getFridgeItems(houseId);
});

final inventoryProvider = Provider.autoDispose<List<FridgeItem>>((ref) {
  final items = ref.watch(fridgeItemsProvider).asData?.value ?? [];
  return items.where((item) => item.status != StockStatus.outOfStock).toList();
});

final shoppingListProvider = Provider.autoDispose<List<FridgeItem>>((ref) {
  final items = ref.watch(fridgeItemsProvider).asData?.value ?? [];
  return items.where((item) => item.isOnShoppingList).toList();
});
