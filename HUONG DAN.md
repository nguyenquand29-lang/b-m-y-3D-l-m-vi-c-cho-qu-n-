# Văn phòng AI 3D – hướng dẫn chạy AI thật

## Cách nhanh nhất: dùng tài khoản Claude đang trả hằng tháng (không cần khoá)
Cài Claude Code, mở PowerShell gõ `claude auth login`, bấm Authorize trên trình duyệt. Văn phòng tự dùng tài khoản đó, góc trên hiện "AI thật: Claude (tài khoản)". Khi đó không cần làm bước 1 và 2 bên dưới.

## 1. Lấy khoá AI (bạn tự làm, mỗi hãng 1 lần)
Chỉ cần ít nhất 1 khoá. Có khoá Claude là chạy được cả văn phòng.

| Bộ não | Lấy khoá ở đâu | Phòng dùng |
|---|---|---|
| Claude | console.anthropic.com → API Keys | Tổng quản, Phật Pháp, Video, Cộng Đồng, Bán Hàng, Kỹ Thuật |
| ChatGPT | platform.openai.com → API keys | Phòng Ảnh |
| Gemini | aistudio.google.com → Get API key | Phong Thuỷ & Bếp, Báo Cáo |

Khoá API tính tiền theo lượt dùng, riêng với gói Claude/ChatGPT bạn đang trả hằng tháng. Gemini thường có mức dùng thử miễn phí; bạn xem lại trang của hãng.

## 2. Dán khoá
Mở file `.env` trong thư mục này bằng Notepad. Dán khoá ngay sau dấu `=`, ví dụ `ANTHROPIC_API_KEY=sk-ant-...`. Lưu file.
Không gửi file `.env` cho ai.

## 3. Mở văn phòng
Bấm đúp `MO VAN PHONG.bat`. Trình duyệt tự mở http://localhost:8787.
- Góc trên có chữ xanh "AI thật: Claude, …" là đã nối.
- Giao việc như cũ. Nhân viên làm xong thì bấm **Xem kết quả** để đọc và chép.
- Mọi kết quả cũng lưu thành file trong thư mục `ket-qua`.
- Tắt văn phòng: đóng cửa sổ đen.

## Nhân viên làm được gì, chưa làm được gì
- Làm được: viết kịch bản, lời thoại, caption, câu lệnh tạo ảnh và quay Flow, kế hoạch, trả lời mẫu cho khách.
- Chưa tự làm: đăng bài, quay Flow, nhắn khách, xem số liệu page thật. Nhân viên soạn sẵn mọi thứ và ghi rõ bạn cần bấm gì.
- Phòng thiếu khoá riêng thì mượn bộ não khác đang có, và ghi "(mượn)" bên cạnh việc.

## Báo lỗi thường gặp
- "Khoá API sai hoặc đã bị xoá": dán lại khoá.
- "Hết hạn mức hoặc hết tiền": nạp tiền tài khoản API của hãng đó.
- "Tên bộ não (MODEL) không đúng": sửa dòng `..._MODEL` trong `.env`, hoặc xoá giá trị đi để dùng mặc định.
