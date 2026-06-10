# Mental Math Mastery - CLI

Các lệnh nhanh để mở app khi quên cách chạy.

## Mở app đóng gói

```powershell
cd "D:\APP tự chế\Calculator"
.\Mental Math Mastery.exe
```

## Chạy bằng Python

```powershell
cd "D:\APP tự chế\Calculator"
python -m http.server 4173
```

Mở trình duyệt tại:

```text
http://127.0.0.1:4173/index.html
```

## Nếu cổng 4173 đang bận

```powershell
cd "D:\APP tự chế\Calculator"
python -m http.server 4180
```

Mở:

```text
http://127.0.0.1:4180/index.html
```

## Chạy trực tiếp

Nếu trình duyệt cho phép mở file local, có thể mở thẳng `index.html`. Cách chạy bằng server ở trên ổn định hơn cho fullscreen, âm thanh và lưu lịch sử.

## Tạo bài luyện nghe từ MP3 bằng Subtitle Edit

1. Mở Subtitle Edit.
2. Kéo file `.mp3` hoặc `.wav` vào phần mềm.
3. Chọn `Video` > `Audio to text (Whisper)`.
4. Chọn model `Whisper Large-v3-turbo`, bấm `Generate`.
5. Lưu kết quả bằng `File` > `Save as` thành file `.srt`.
6. Trong app, vào `Luyện nghe`, tải cả file nghe và file `.srt`.
7. Chọn dạng bài `Điền vào chỗ trống` hoặc `Trắc nghiệm`, rồi bấm `Tạo bài điền từ`.

## Tạo transcript trực tiếp từ MP3/WAV bằng Gemini

Trong app, vào `Luyện nghe`:

1. Tải file MP3/WAV ở `File nghe`.
2. Dán Gemini API key vào ô `Gemini API key cho transcript từ file`.
3. Bấm `MP3/WAV → Transcript`.
4. Transcript sẽ hiện ở khung bên phải và app tự tạo bài test.

Lưu ý: cách Gemini nhanh hơn workflow `.srt`, nhưng không có mốc thời gian chuẩn từng câu. Nếu cần nút nghe lại đúng timestamp, dùng Subtitle Edit/Whisper để tạo `.srt`.

## OCR PDF offline bằng PaddleOCR

Chạy server OCR local trước:

```powershell
cd "D:\APP tự chế\Calculator"
pip install paddleocr pymupdf pillow
python .\paddle_ocr_server.py
```

Trong app:

1. Vào `Luyện đọc`.
2. Chọn một engine ở `Xử lý PDF/OCR`:
   - `PaddleOCR OCR cơ bản`
   - `PP-DocLayoutV3 / PP-StructureV3`
   - `PaddleOCR-VL-1.6-0.9B`
3. Upload PDF.
4. Bấm `AI lọc bài báo`; nếu API cloud lỗi, app tự fallback sang formatter nội bộ.

Với engine layout/VL, cài thêm:

```powershell
pip install -U "paddleocr[doc-parser]" pymupdf pillow
```

Nếu app báo không kết nối được PaddleOCR local server, bản mới sẽ tự fallback sang `PDF.js text layer`. Kiểm tra cửa sổ đang chạy `python .\paddle_ocr_server.py` hoặc để EXE tự bật server khi mở app.

Sau khi OCR/PDF đọc xong, phần luyện đọc sẽ giữ snapshot trang PDF 640x640 để xem bảng/ảnh trong ngữ cảnh. AI lọc bài báo chỉ dùng text sạch; phần Abstract, nội dung trước Introduction và References sẽ bị cắt khỏi văn bản đọc.

## Ollama model trong luyện đọc

Panel đọc có sẵn nhiều model để chọn: `nemotron-3-super:cloud`, `llama3.3:70b`, `llama3.2:latest`, `qwen3:latest`, `qwen2.5:latest`, `gemma3:latest`, `mistral:latest`, `deepseek-r1:latest`, `phi4:latest`.

Bấm `↻ Model` để tải danh sách model thật từ Ollama local/cloud.

## EXE mở nhầm bản cũ

Launcher hiện đã được chỉnh để mỗi lần mở `.exe` sẽ chọn port trống và chạy đúng thư mục app vừa extract. Nếu vẫn thấy bản cũ, đóng các cửa sổ app cũ hoặc dừng các server Python đang chạy rồi mở lại `.exe`.

## Build lại file EXE

Nếu vừa sửa `index.html`, chạy:

```powershell
cd "D:\APP tự chế\Calculator"
iexpress.exe /N "Build Mental Math Mastery.sed"
```

Nếu đường dẫn có dấu khiến IExpress không cập nhật, build qua thư mục tạm không dấu rồi copy file `.exe` về lại thư mục app.
