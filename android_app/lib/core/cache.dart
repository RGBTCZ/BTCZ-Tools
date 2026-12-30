class _Entry {
  final dynamic value;
  final int expiresAt;
  _Entry(this.value, this.expiresAt);
}

class TtlCache {
  final Map<String, _Entry> _store = {};

  dynamic get(String key) {
    final e = _store[key];
    if (e == null) return null;
    if (DateTime.now().millisecondsSinceEpoch >= e.expiresAt) {
      _store.remove(key);
      return null;
    }
    return e.value;
  }

  void set(String key, dynamic value, int ttlSeconds) {
    _store[key] =
        _Entry(value, DateTime.now().millisecondsSinceEpoch + ttlSeconds * 1000);
  }

  void clear() => _store.clear();
}
