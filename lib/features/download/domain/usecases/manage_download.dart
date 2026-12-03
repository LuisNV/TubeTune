import '../../../../core/usecase/usecase.dart';
import '../../../../core/utils/result.dart';
import '../repositories/download_repository.dart';

enum DownloadAction { cancel, retry, remove }

class ManageDownloadParams {
  const ManageDownloadParams(this.id, this.action);
  final String id;
  final DownloadAction action;
}

/// Huỷ / thử lại / xoá một mục trong hàng đợi.
class ManageDownload implements UseCase<Unit, ManageDownloadParams> {
  const ManageDownload(this._repo);
  final DownloadRepository _repo;

  @override
  Future<Result<Unit>> call(ManageDownloadParams params) async {
    switch (params.action) {
      case DownloadAction.cancel:
        _repo.cancel(params.id);
      case DownloadAction.retry:
        _repo.retry(params.id);
      case DownloadAction.remove:
        _repo.remove(params.id);
    }
    return const Success(unit);
  }
}
