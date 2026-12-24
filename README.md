# TubeTune

Ứng dụng **Flutter desktop** (Windows / macOS / Linux) tải từ link YouTube thành **MP3/M4A** hoặc
**video MP4** (480p / 720p / 1080p / tốt nhất), có cắt đoạn (kéo tay cầm, kéo cả khung, gõ thời gian),
nghe thử, fade in/out (cả hình và tiếng với MP4), nhạc chuông ≤ 40 giây, hàng đợi tải và lịch sử.
Giao diện theo thiết kế "YouTube to MP3 – Giao diện" (Màn hình chính + Cắt đoạn).

> Chỉ tải nội dung bạn có quyền sử dụng.

## Yêu cầu

- Flutter stable ≥ 3.50 (Dart ≥ 3.14, dùng `package:material_ui`)
- [`yt-dlp`](https://github.com/yt-dlp/yt-dlp) và [`ffmpeg`](https://ffmpeg.org): **không cần cài tay**.
  Lần đầu mở, nếu máy chưa có, app tự tải bản chính thức về thư mục riêng của nó
  (xem *Công cụ tự tải* bên dưới). Vẫn có thể dùng bản trong `PATH`/Homebrew hoặc chỉ đường dẫn trong **Cài đặt**.
- Linux: `libgtk-3-dev`, `libgstreamer1.0-dev`, `libgstreamer-plugins-base1.0-dev` (cho nghe thử)

```bash
flutter pub get
flutter run -d linux     # hoặc windows / macos
```

## Kiến trúc: Bloc/Cubit (flutter_bloc) + Clean Architecture, chia theo feature

```
lib/
├── main.dart
├── app/                      # Composition root – nơi DUY NHẤT nối các feature với nhau
│   ├── di.dart               # get_it: đăng ký data → domain → presentation cho từng feature
│   ├── bootstrap.dart        # nối sự kiện giữa feature (download/trim → history)
│   ├── app_router.dart       # route → màn hình + Bloc/Cubit theo vòng đời màn hình
│   └── app.dart
├── core/                     # Dùng chung, KHÔNG import feature nào
│   ├── error/                # Failure (domain) & Exception (data)
│   ├── usecase/              # UseCase / StreamUseCase
│   ├── utils/                # Result<T>, định dạng thời gian, tên file
│   ├── process/              # ProcessRunner, YtDlpClient, FfmpegClient, ToolPaths
│   ├── platform/             # FileLauncher (mở file / thư mục)
│   ├── presentation/         # SafeCubit, UiMessage
│   ├── navigation/           # Tên route
│   ├── theme/                # Màu & theme theo thiết kế
│   └── widgets/              # AppCard, FolderField, PageScaffold, …
└── features/
    ├── video_info/           # Lấy thông tin video/playlist từ link
    ├── download/             # Hàng đợi tải, chất lượng, tải bằng yt-dlp
    ├── trim/                 # Cắt đoạn: waveform, nghe thử, fade, xuất file
    ├── history/              # Lịch sử file đã tải
    ├── settings/             # Thư mục lưu, bitrate mặc định, đường dẫn yt-dlp/ffmpeg
    ├── tools/                # Tự tải / cập nhật yt-dlp và ffmpeg
    └── home/                 # Màn hình chính – chỉ presentation, điều phối các feature
```

Mỗi feature có cấu trúc Clean riêng:

```
features/<feature>/
├── domain/          # Thuần Dart, không phụ thuộc Flutter hay tầng data
│   ├── entities/
│   ├── repositories/    # interface
│   └── usecases/
├── data/
│   ├── datasources/     # yt-dlp, ffmpeg, shared_preferences, file_selector, audioplayers…
│   ├── models/          # (de)serialize ↔ entity
│   └── repositories/    # implement interface của domain, đổi Exception → Failure
└── presentation/
    ├── bloc/ | cubit/   # Bloc: <x>_bloc + _event + _state; Cubit: <x>_cubit + _state. Chỉ gọi use case
    ├── views/           # màn hình
    └── widgets/
```

### Quy tắc phụ thuộc

- `presentation → domain ← data`; `domain` không biết gì về Flutter / data.
- **Phần đơn giản dùng Cubit, phần phức tạp dùng Bloc:**

  | Bloc (event + transformer) | Vì sao |
  |---|---|
  | `VideoInfoBloc` | `restartable()`: link mới huỷ yêu cầu cũ đang chờ |
  | `HomeBloc` | gõ link `restartable()` + chờ 600ms (debounce); Tải / Cắt đoạn `droppable()` |
  | `TrimBloc` | nhiều nguồn event (kéo, gõ, trình phát, xuất file); tải lại `restartable()`, xuất `droppable()`, phát/dừng `sequential()` |

  Cubit: `SettingsCubit`, `ToolsCubit`, `DownloadOptionsCubit`, `DownloadQueueCubit`, `HistoryCubit`.
- View đọc state bằng `context.watch<X>().state` (hoặc `context.select`). Với Cubit gọi hàm qua
  `context.read<XCubit>()`; với Bloc gửi event `context.read<XBloc>().add(...)`.
  State bất biến, có `copyWith`.
- Kết quả cần màn hình xử lý (mở Cắt đoạn, đóng Cắt đoạn trả kết quả) là *hiệu ứng một lần* trong state
  (`HomeState.trimNavigation`, `TrimState.outcome`), màn hình nghe bằng `BlocListener`.
- Thông báo một lần (SnackBar) là `UiMessage` trong state, hiện bằng `MessageListener` (`BlocListener`).
- Cubit sống suốt app (Settings, Tools, DownloadQueue) do get_it giữ, cấp qua `BlocProvider.value`;
  Bloc/Cubit theo màn hình (Home, VideoInfo, DownloadOptions, Trim, History) tạo bằng `BlocProvider(create:)` và tự `close` khi rời màn hình.
- Repository trả `Result<T>` (`Success` / `Error(Failure)`), không ném exception lên trên.
- Feature không gọi data/presentation của feature khác. Việc ánh xạ giữa các feature
  (VideoInfo → DownloadRequest, TrimOutcome → ClipRange, sự kiện tải xong → lịch sử)
  nằm ở `home` (điều phối màn hình chính) và `app/` (composition root).
- `core` chỉ khai báo interface `ToolPaths`; feature `settings` cung cấp bản cài đặt thật.

### Luồng chính

1. Dán link → `HomeBloc` → `VideoInfoBloc` (`VideoInfoRequested`) → `FetchVideoInfo` →
   `VideoInfoRepository` → `yt-dlp --dump-single-json` → hiện **Xem trước**.
2. **Tải MP3** → `EnqueueDownloads` → `DownloadRepositoryImpl` (hàng đợi, tối đa 2 tác vụ song song)
   → `yt-dlp -x --audio-format mp3 --audio-quality 320K [--embed-metadata --embed-thumbnail]`.
   Playlist được thêm thành từng mục.
3. **Cắt đoạn trước khi tải** → `TrimPage` (`TrimBloc`):
   tải audio gốc vào bộ nhớ tạm, `ffmpeg` giải mã PCM để vẽ waveform, nghe thử bằng `audioplayers`.
   - **Cắt & tải về máy**: `ExportClip` → `ffmpeg -ss … -to … -af afade…` ngay lập tức.
   - **Thêm vào hàng đợi**: trả `TrimOutcome` về màn hình chính → thêm vào hàng đợi với `ClipRange`.
4. Tải/xuất xong → `bootstrap.dart` ghi vào **Lịch sử**.

## Kiểm tra

```bash
flutter analyze
flutter test
```

## Tách theo phân cảnh

Video có phân cảnh (chapters, do người đăng ghi mốc thời gian trong mô tả hoặc YouTube tự tạo)
được yt-dlp trả về trong `chapters`:

- **Màn hình chính** hiện thẻ *Phân cảnh*: tick chọn rồi **Tải N phân cảnh**. Mỗi phân cảnh thành
  một file `01 - <tên phân cảnh>.<mp3|mp4>`, lưu chung thư mục `<thư mục lưu>/<tên video>/`.
- Tầng data **chỉ tải video gốc một lần** (`_SharedSource` trong `AudioDownloadDataSourceImpl`), các
  phân cảnh cắt từ bản đó; bản gốc được giữ thêm 10 phút rồi xoá.
- Nút kéo ở mỗi phân cảnh mở **Cắt đoạn** với đúng phân cảnh đó; trong Cắt đoạn có hàng nút phân cảnh
  để chọn nhanh rồi tinh chỉnh.
- Video không có phân cảnh thì thẻ không hiện.

## Công cụ tự tải (yt-dlp, ffmpeg)

Feature `tools` tải bản chính thức về `<Application Support>/bin` của app:

| Hệ điều hành | yt-dlp | ffmpeg (+ ffprobe) |
|---|---|---|
| macOS | `yt-dlp_macos` (GitHub yt-dlp) | martin-riedl.de (arm64/x86_64), dự phòng evermeet.cx |
| Windows | `yt-dlp.exe` | BtbN FFmpeg-Builds `win64-gpl.zip` |
| Linux | `yt-dlp_linux` / `_aarch64` | BtbN FFmpeg-Builds `linux64`/`linuxarm64` `.tar.xz` |

- Khi mở app: thiếu công cụ nào thì tự tải nền, màn hình chính hiện tiến độ.
- **Cài đặt → Công cụ**: nút *Cập nhật yt-dlp* (nên bấm khi YouTube báo lỗi) và *Cài còn thiếu*.
- `ProcessRunner.resolve` ưu tiên thư mục này, rồi mới đến `PATH`/Homebrew.
- Giải nén bằng `tar` có sẵn trên macOS, Linux và Windows 10+.
- macOS: file do app tự tải (không qua trình duyệt) không bị gắn quarantine nên chạy được ngay.
- ffmpeg bản GPL: app không đóng gói ffmpeg mà để người dùng tự tải về máy họ.

## Build & cập nhật phiên bản (macOS)

Số phiên bản nằm ở `pubspec.yaml` (`version: 1.0.0+1` = tên phiên bản `1.0.0`, build `1`)
và hiện trong **Cài đặt** của app.

```bash
./scripts/release_macos.sh          # tăng patch: 1.0.0+1 -> 1.0.1+2, build, cài đè /Applications
./scripts/release_macos.sh minor    # 1.0.1+2 -> 1.1.0+3
./scripts/release_macos.sh major    # -> 2.0.0+…
./scripts/release_macos.sh 1.4.0    # đặt phiên bản cụ thể
./scripts/release_macos.sh keep     # giữ số phiên bản, chỉ build lại
```

Script build bản release, cài đè `TubeTune.app` vào `/Applications` và tạo file zip trong `dist/`.
Sau mỗi lần cài bản mới, kiểm tra lại quyền **Full Disk Access** của TubeTune (macOS có thể coi bản build
mới là app khác).

## Logo & icon

Logo: chữ **T** ghép từ các thanh sóng âm, nền `#E11D48` bo góc.
File gốc: `assets/logo/tubetune.svg`; trong app vẽ bằng `lib/core/widgets/logo_mark.dart`.
Sinh lại icon macOS / Windows / Linux sau khi sửa logo:

```bash
python3 -m pip install Pillow
python3 scripts/generate_icons.py
```
