import 'package:flutter/foundation.dart';

import '../core/api/api_session.dart';
import '../data/mock_data.dart';
import '../repositories/customer_repository.dart';

/// Loads restaurants, categories and menus from the API into [MockData]'s
/// lists so every customer screen shows live data. Without a reachable API the
/// bundled demo catalog stays in place, so the app still works offline.
class CatalogProvider extends ChangeNotifier {
  CatalogProvider({CustomerRepository? repository}) : _repo = repository ?? CustomerRepository();

  final CustomerRepository _repo;

  bool _loading = false;
  bool _live = false;
  String? _error;
  DateTime? _loadedAt;

  bool get loading => _loading;

  /// True once the catalog came from the server.
  bool get isLive => _live;
  String? get error => _error;

  Future<void> load({bool force = false}) async {
    if (_loading) return;
    if (!force && _loadedAt != null && DateTime.now().difference(_loadedAt!) < const Duration(minutes: 2)) {
      return;
    }
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final results = await Future.wait([
        _repo.categories(),
        _repo.restaurants(),
        _repo.foods(),
      ]);
      final restaurants = results[1] as List;
      if (restaurants.isNotEmpty) {
        MockData.categories = List.unmodifiable(results[0]);
        MockData.restaurants = List.unmodifiable(restaurants);
        MockData.foods = List.unmodifiable(results[2]);
        _live = true;
      }
      _loadedAt = DateTime.now();
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Display name for a category in the current language.
  static String categoryName(String id) {
    for (final c in MockData.categories) {
      if (c.id == id) {
        return ApiSession.language == 'am' && (c.nameAm ?? '').isNotEmpty ? c.nameAm! : c.name;
      }
    }
    return id;
  }
}
