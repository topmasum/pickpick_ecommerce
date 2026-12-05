import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers (on this device) the products a customer opened and what they searched for.
/// Used by the "Just for you" section on the home page.
class HistoryProvider extends ChangeNotifier {
  static const _viewedKey = 'history_viewed_v1';
  static const _searchKey = 'history_search_v1';
  static const maxViewed = 8;
  static const maxSearches = 5;

  List<String> _viewed = []; // product ids, most recent first
  List<String> _searches = []; // lowercase terms, most recent first

  List<String> get viewed => List.unmodifiable(_viewed);
  List<String> get searches => List.unmodifiable(_searches);
  bool get isEmpty => _viewed.isEmpty && _searches.isEmpty;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      _viewed = List<String>.from(jsonDecode(prefs.getString(_viewedKey) ?? '[]'));
      _searches = List<String>.from(jsonDecode(prefs.getString(_searchKey) ?? '[]'));
    } catch (_) {
      _viewed = [];
      _searches = [];
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_viewedKey, jsonEncode(_viewed));
    await prefs.setString(_searchKey, jsonEncode(_searches));
  }

  void addViewed(String productId) {
    if (_viewed.isNotEmpty && _viewed.first == productId) return;
    _viewed
      ..remove(productId)
      ..insert(0, productId);
    if (_viewed.length > maxViewed) _viewed = _viewed.sublist(0, maxViewed);
    _save();
    notifyListeners();
  }

  void addSearch(String term) {
    final t = term.trim().toLowerCase();
    if (t.length < 2) return;
    // "jack" then "jacket": keep only the longer one
    _searches.removeWhere((s) => s == t || t.startsWith(s) || s.startsWith(t));
    _searches.insert(0, t);
    if (_searches.length > maxSearches) _searches = _searches.sublist(0, maxSearches);
    _save();
    notifyListeners();
  }

  void clear() {
    _viewed = [];
    _searches = [];
    _save();
    notifyListeners();
  }
}
