import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Lớp cơ sở cho mọi Cubit: bỏ qua `emit` sau khi đã `close`
/// (vd. tác vụ bất đồng bộ xong khi người dùng đã rời màn hình).
abstract class SafeCubit<S> extends Cubit<S> {
  SafeCubit(super.initialState);

  @protected
  void safeEmit(S state) {
    if (!isClosed) emit(state);
  }
}
