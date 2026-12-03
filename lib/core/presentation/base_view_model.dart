import 'package:flutter/foundation.dart';

/// Lớp cơ sở cho mọi ViewModel: an toàn khi notify sau dispose.
abstract class BaseViewModel extends ChangeNotifier {
  bool _disposed = false;
  bool get isDisposed => _disposed;

  @protected
  void notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
