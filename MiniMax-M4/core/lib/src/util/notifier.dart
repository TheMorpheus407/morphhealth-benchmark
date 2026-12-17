/// Minimaler Beobachter-Mechanismus ohne Flutter-Abhängigkeit.
library;

typedef VoidCallback = void Function();

class ChangeNotifier {
  final List<VoidCallback> _listeners = <VoidCallback>[];
  bool _disposed = false;

  bool get hasListeners => _listeners.isNotEmpty;

  void addListener(VoidCallback listener) {
    if (_disposed) return;
    _listeners.add(listener);
  }

  void removeListener(VoidCallback listener) {
    _listeners.remove(listener);
  }

  void notifyListeners() {
    if (_disposed || _listeners.isEmpty) return;
    for (final listener in List<VoidCallback>.of(_listeners)) {
      listener();
    }
  }

  void dispose() {
    _disposed = true;
    _listeners.clear();
  }
}
