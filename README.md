# Văn phòng AI 3D

Một văn phòng 3D chạy trên trình duyệt. Bạn giao việc, **Tổng quản AI** chia việc xuống 8 phòng ban. Nhân viên AI trong từng phòng làm bằng **Claude, ChatGPT hoặc Gemini**, rồi trả kết quả để đọc và chép ngay.

- Nhân vật 3D ngồi theo phòng. Giao việc thì có quả cầu bay tới người nhận, camera phóng tới phòng đó.
- Nút "Sửa văn phòng": đổi tên phòng, AI phòng dùng, màu phòng. Mỗi phòng 1–3 nhân viên, chọn tên, nam hay nữ, màu áo.
- Bảng việc toàn văn phòng: chờ, đang làm, xong, cần xem lỗi.
- Chạy trên Windows bằng PowerShell có sẵn, **không cần cài Node hay Python**.

## Chạy thử nhanh

1. Tải kho này về máy: nút **Code → Download ZIP**, rồi giải nén.
2. Chọn **một** trong hai cách nối AI:
   - **Cách A – dùng tài khoản Claude đang trả hằng tháng (không cần khoá API).** Cài [Claude Code](https://claude.com/claude-code), rồi mở PowerShell gõ `claude auth login` và bấm **Authorize** trên trình duyệt. Văn phòng tự dùng tài khoản này cho các phòng Claude.
   - **Cách B – dùng khoá API.** Đổi tên `.env.example` thành `.env`, mở bằng Notepad, dán khoá sau dấu `=` rồi lưu.
     - Claude: console.anthropic.com → API Keys
     - ChatGPT: platform.openai.com → API keys
     - Gemini: aistudio.google.com → Get API key

     Chỉ cần ít nhất 1 khoá. Phòng thiếu khoá sẽ mượn AI khác đang có.
3. Bấm đúp `MO VAN PHONG.bat`. Trình duyệt tự mở http://localhost:8787. Góc trên có chữ xanh "AI thật: …" là đã nối.

Không nối AI nào thì văn phòng vẫn mở được, nhân viên chạy giả lập.

## Các file

| File | Dùng để |
|---|---|
| `index.html` | Giao diện văn phòng 3D (Three.js) |
| `server.ps1` | Server Tổng quản: phục vụ trang, gọi Claude (khoá API hoặc tài khoản Claude Code) / OpenAI / Gemini, lưu kết quả vào `ket-qua/` |
| `MO VAN PHONG.bat` | Bấm đúp để mở văn phòng |
| `.env.example` | Mẫu file khoá. Đổi tên thành `.env` |
| `HUONG DAN.md` | Hướng dẫn chi tiết và cách xử lý lỗi |

## Phòng nào dùng AI nào

Ô "AI" của phòng có chữ **ChatGPT** thì dùng OpenAI, có chữ **Gemini** thì dùng Gemini, còn lại dùng Claude. Muốn đổi thì bấm "Sửa văn phòng" và sửa ô đó. Muốn đổi bản AI của từng hãng thì sửa các dòng `..._MODEL` trong `.env`.

## An toàn

- `server.ps1` chỉ nghe trên `localhost`, máy khác không gọi vào được.
- Mọi lệnh gọi API phải kèm header riêng `X-VP`, nên trang web lạ không gọi lén được.
- Không đưa file `.env` lên GitHub hay gửi cho ai. `.gitignore` đã chặn sẵn file này.
- Khoá API tính tiền theo lượt dùng. Cách A dùng hạn mức gói Claude hằng tháng.
- Ở cách A, nhân viên chạy Claude Code ở chế độ hạn chế, không có công cụ: chỉ viết chữ, không đọc sửa file hay chạy lệnh trên máy.

## Giới hạn hiện tại

Nhân viên làm phần chữ: kịch bản, caption, câu lệnh tạo ảnh hoặc quay video, kế hoạch, trả lời khách. Nhân viên chưa tự đăng bài, chưa quay video, chưa nhắn khách: các việc này được soạn sẵn kèm hướng dẫn bấm gì.
