/// Thông báo hiện một lần (SnackBar). Mỗi lần tạo là một đối tượng mới,
/// nên cùng nội dung vẫn được hiện lại nếu xảy ra lần nữa.
class UiMessage {
  UiMessage(this.text);
  final String text;
}

/// Giá trị mặc định của tham số `copyWith`, để phân biệt "không đổi" với "đặt null".
const keep = Object();
