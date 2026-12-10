import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers the house you last opened on this device, so the app reopens
/// there instead of on your first house.
class HouseMemory {
  HouseMemory._(this._prefs, this._last);

  /// Keeps the choice in memory only. Used in tests and as the default.
  HouseMemory.inMemory([this._last]) : _prefs = null;

  static const _key = 'lastHouseId';

  final SharedPreferences? _prefs;
  String? _last;

  /// Reads the saved choice. Falls back to [HouseMemory.inMemory] if the
  /// device storage can't be opened.
  static Future<HouseMemory> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return HouseMemory._(prefs, prefs.getString(_key));
    } catch (e) {
      debugPrint('House memory unavailable: $e');
      return HouseMemory.inMemory();
    }
  }

  String? get lastHouseId => _last;

  void remember(String? houseId) {
    if (houseId == null || houseId == _last) return;
    _last = houseId;
    _prefs?.setString(_key, houseId).catchError((Object e) {
      debugPrint('Could not save the last house: $e');
      return false;
    });
  }
}

final houseMemoryProvider = Provider<HouseMemory>(
  (ref) => HouseMemory.inMemory(),
);

/// The house to open from [houseIds]: the one you last opened if you still
/// belong to it, otherwise the first. Null when you're in no house.
String? pickHouse(List<String> houseIds, String? last) {
  if (houseIds.isEmpty) return null;
  return houseIds.contains(last) ? last : houseIds.first;
}
