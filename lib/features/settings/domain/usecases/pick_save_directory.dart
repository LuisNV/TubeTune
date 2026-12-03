import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../repositories/settings_repository.dart';

/// Chọn thư mục lưu mới và lưu vào cài đặt. Trả về `null` nếu huỷ.
class PickSaveDirectory implements UseCase<String?, NoParams> {
  const PickSaveDirectory(this._repo);
  final SettingsRepository _repo;

  @override
  Future<Result<String?>> call(NoParams params) async {
    final picked = await _repo.pickDirectory(initial: _repo.current.saveDirectory);
    final dir = picked.valueOrNull;
    if (dir == null) return picked;
    final saved = await _repo.save(_repo.current.copyWith(saveDirectory: dir));
    return saved.fold((f) => Error(f), (s) => Success(s.saveDirectory));
  }
}
