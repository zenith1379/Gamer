# Mental Math Mastery - Tổng quan tính năng

README này dùng để đọc lại nhanh khi cần tiếp tục phát triển app. App chính là một web app single-file trong `index.html`, được đóng gói thành `Mental Math Mastery.exe` bằng IExpress và launcher PowerShell.

## File quan trọng

- `index.html`: toàn bộ UI/CSS/JavaScript của web app.
- `Mental Math Mastery.exe`: bản desktop app đóng gói, bấm để chạy.
- `Launch Mental Math Mastery.ps1`: launcher mở server local `127.0.0.1:4173` nếu có Python, fallback mở file HTML trực tiếp.
  - Đã sửa launcher để mỗi lần mở EXE chọn port trống và chạy đúng thư mục EXE vừa extract, tránh mở nhầm server/app cũ ở port `4173`.
- `CLI.md`: lệnh mở app, chạy server, workflow Subtitle Edit/Whisper, build lại EXE.
- `Build Mental Math Mastery.sed`: cấu hình IExpress cũ. Đường dẫn có dấu đôi khi không cập nhật file EXE, nên build qua thư mục tạm ASCII ổn định hơn.
  - `InsideCompressed` phải là `1` để EXE tự chứa `index.html`, launcher, `CLI.md`, `README.md`.
- `mobile_calculator/`: bản Flutter cũ, không phải app desktop chính.

## Giao diện chung

- Phong cách Cyberpunk Dark Mode: nền gần đen, chữ trắng, viền neon mảnh.
- Tab chính: `Tính nhanh`, `Luyện gõ`, `Bấm ô`, `Luyện đọc`, `Luyện nghe`, `Mindmap`, `Lý thuyết`.
- Có nhạc nền upload MP3 trong app. Nhạc lặp lại khi bắt đầu các trò chơi/luyện tập.
- Có nút loa nổi để bật/tắt nhạc.
- Header có box `Điểm danh` khi mới mở app: hiện các ngày `Thứ 2` đến `Chủ nhật`; chỉ ngày hôm nay bấm được. Sau khi tick, app lưu vào localStorage và ẩn box trong ngày đó.
- Fullscreen dùng chủ yếu qua nút trong từng module hoặc phím tắt đã cấu hình. Với `Bấm ô`, fullscreen là màn đen thật, chỉ có ô mục tiêu.

## Tính nhanh

- Chọn mức người chơi: nhi đồng, học sinh, chuyên gia.
- Chế độ: Blitz, Marathon, và các cấu hình thời gian gồm cả không giới hạn.
- Hỗ trợ trắc nghiệm mặc định, đúng/sai, nhập đáp án thường, và dạng ma trận.
- Phép tính: cộng, trừ, nhân, chia, bình phương, mix phép tính, ma trận.
- Số lượng phần tử chỉ nên hiện `3`, `4`, hoặc `Mix`; áp dụng cho cả biểu thức/phép tính được chọn.
- Có giới hạn số tự tùy chọn.
- Có phản hồi đúng/sai trước khi đổi câu: đúng xanh, sai đỏ.
- Có công thức/mẹo xem ngay trong khi chơi.
- Có mode vô tận để chơi đến khi người dùng tự dừng.
- Có hỗ trợ ngoặc cho biểu thức mix khi cần để rõ thứ tự tính.

## Luyện gõ

- Mục tiêu là luyện typing theo QA chủ đề IELTS/tiếng Việt/tiếng Anh.
- Giao diện chỉ nổi bật `Câu hỏi` và `Từ khóa & bố cục`.
- Các dropdown `IELTS band`, `Mức luyện`, `Tùy chọn độ dài`, `Mẫu QA theo chủ đề` được ẩn khỏi giao diện chính; logic cũ vẫn giữ để không phá dữ liệu.
- Có lưu trữ bài luyện theo chủ đề bằng localStorage: nhập tên bài, bấm `Lưu`, chọn lại trong danh sách cùng chủ đề.
- Khi gõ, khung target tự cuộn theo dòng/ký tự hiện tại để người dùng không phải tự lăn chuột.
- `Trả lời mẫu` không hiện mặc định. Chỉ hiện qua icon mắt.
- Có icon SVG thật:
  - Mắt: ẩn/hiện từ khóa & bố cục.
  - Bút edit: sửa câu trả lời mẫu.
  - Mũi tên: chuyển sang phần tiếp theo.
- Câu trả lời mẫu có thể edit, lưu lại vào localStorage, sau khi lưu thì editor tự ẩn.
- Nội dung luyện gõ được chia thành nhiều phần; dưới khung gõ chỉ hiện `Phần x/y`.
- Gõ hết phần hiện tại thì chuyển sang phần tiếp theo; có nút next để chuyển thủ công.
- Có nút dừng thời gian/pause để không tính thời gian.
- Khi hoàn tất bài sẽ hiện box thống kê: thời gian, độ chính xác, WPM, số phần hoàn thành.
- Có double click/click vào từ để tra từ điển.
- Có fullscreen cho phần luyện gõ, tránh dùng phím `F` đơn vì dễ nhầm khi đang gõ.

## Bấm ô

- Game phản xạ chuột: bấm ô nhỏ xuất hiện liên tiếp.
- Mặc định mong muốn: xuất hiện ngẫu nhiên khắp màn hình, 180 giây, 100 ô, tốc độ nhanh.
- Có tùy chỉnh:
  - Số lượng ô.
  - Thời gian.
  - Tốc độ/tần số.
  - Vị trí xuất hiện: rìa trái/phải hoặc ngẫu nhiên khắp màn hình.
- Ô có nhiều kích thước; ô nhỏ hơn cho điểm cao hơn.
- Có mode vô tận.
- Fullscreen của bấm ô phải là màn đen hoàn toàn, kích thước full màn hình, chỉ có ô mục tiêu.
- Không dùng hai vạch dọc rìa nữa.

## Luyện đọc

- Người dùng có thể dán văn bản hoặc dùng nội dung mẫu theo chủ đề.
- Provider mặc định hiện tại là `API Cloud` qua OpenAI-compatible endpoint của Ollama.
- Model mặc định cho phần đọc: `nemotron-3-super:cloud`.
- API key Ollama cloud đã được điền sẵn trong ô `API Key` của panel đọc theo yêu cầu người dùng.
- Có thêm ô `Gemini API key dùng chung` trong panel đọc; key tại đây được dùng fallback cho các hàm Gemini ở phần nghe/mindmap.
- Có các mức độ văn bản theo độ dài, ví dụ 400-500 từ, 600-700 từ.
- Có tùy chọn `Toàn bộ văn bản`, đang là mặc định để PDF/bài dài không bị cắt xuống 400-500 từ.
- Chủ đề: sức khỏe, AI, tin tức, khoa học, công nghệ, thói quen đọc, và các chủ đề mở rộng.
- Font đọc phải rõ, đẹp cho tiếng Việt và tiếng Anh; tránh lỗi chữ có dấu bị tách xa nhau.
- Khi đọc, người dùng di chuột theo thứ tự từ trái sang phải, trên xuống dưới.
- UI luyện đọc hiện đã bỏ phần tốc độ/WPM và lịch sử tốc độ; kết thúc bài chỉ tập trung vào thời gian đọc và số từ.
- Điểm danh khi mở app là modal phủ mờ toàn màn hình, không chiếm chỗ trong header. Tick đúng ngày hiện tại thì modal tự đóng, ngày đã tick được lưu vào `localStorage` trong danh sách `attendance:dates` và key tương thích `attendance:YYYY-MM-DD`.
- Nếu chuột lệch không quá lớn, app tự gióng vào ô đọc gần nhất.
- Khi tới cuối dòng, con trỏ/hướng đọc tự chuyển xuống đầu dòng tiếp theo.
- Đang ở dòng nào thì mũi tên chỉ đúng dòng đó.
- Khi di chuột tới đâu, chữ được gạch ngang/highlight tới đó.
- Nếu chưa đọc đúng từ trước thì không tự nhảy qua từ sau.
- Có reset.
- Đọc xong hiện thống kê: thời gian đọc, số từ đã đọc, tốc độ đọc/WPM.
- Có chế độ đọc lần 2.
- Có từ điển Anh-Việt khi double click vào từ, kèm IPA/UK/US và nút phát âm.
- Phần AI lọc bài báo cần bỏ quảng cáo, caption ảnh, newsletter, metadata, tiêu đề râu ria, nội dung không liên quan.
- Highlight keyword chỉ dùng ít, chủ yếu cho danh từ/cụm danh từ chính; không in nghiêng/in đậm quá nhiều.
- Có chọn model AI và prompt để kiểm tra/chỉnh prompt.
- Mặc định ưu tiên DeepSeek-R1 cho phần đọc/QA.
- Prompt đọc PDF/website đã chuyển sang chế độ full extraction: giữ đầy đủ nội dung chính theo thứ tự gốc, không tóm tắt; chỉ loại rác như quảng cáo, menu, caption ảnh, sidebar, header/footer lặp.
- PDF upload hiện chỉ lấy text sạch bằng PDF.js, không hiển thị snapshot ảnh/trang phía dưới bài đọc.
- Có tùy chọn OCR offline bằng PaddleOCR local server:
  - Chọn `PaddleOCR OCR cơ bản`, `PP-DocLayoutV3 / PP-StructureV3`, hoặc `PaddleOCR-VL-1.6-0.9B` trong phần `Xử lý PDF/OCR`.
  - Chạy `python paddle_ocr_server.py` trước khi upload PDF.
  - Bản EXE sẽ tự cố gắng bật `paddle_ocr_server.py` khi mở app nếu có Python.
  - Cài phụ thuộc cơ bản nếu thiếu: `pip install paddleocr pymupdf pillow`.
  - Với PP-DocLayoutV3/PaddleOCR-VL cần PaddleOCR 3.x doc parser: `pip install -U "paddleocr[doc-parser]" pymupdf pillow`.
  - App gửi PDF tới `http://127.0.0.1:8765/ocr`, không dùng API cloud.
  - Nếu báo không kết nối được PaddleOCR local server, app tự fallback sang `PDF.js text layer`; nguyên nhân thường là server chưa chạy, thiếu package hoặc firewall chặn.
- Ollama/OpenAI-compatible panel có sẵn nhiều model ngoài `nemotron-3-super:cloud`: `llama3.3:70b`, `llama3.2`, `qwen3`, `qwen2.5`, `gemma3`, `mistral`, `deepseek-r1`, `phi4`. Có thể bấm `↻ Model` để lấy danh sách thật từ Ollama.
- Nếu model cloud chỉ trả về tiêu đề/đoạn quá ngắn như `Bài viết đã lọc`, app tự fallback sang formatter nội bộ để vẫn hiển thị nội dung PDF.js đã đọc được.
- Với PDF học thuật, prompt và hậu xử lý nội bộ đều yêu cầu bỏ phần trước `Introduction`, gồm tác giả/affiliation/email/DOI/copyright và cả `Abstract/Tóm tắt`; nội dung đọc bắt đầu từ `Introduction/Mở đầu` hoặc phần thân bài đầu tiên sau Abstract.
- Phần `References/Bibliography/Works Cited/Tài liệu tham khảo` bị cắt bỏ hoàn toàn cả khi model AI lỡ trả lại.
- Khi bấm `AI lọc bài báo` sau OCR, app dùng chính văn bản OCR trong ô dán làm input cho model. Nếu model trả title chung chung như `Bài viết đã lọc`, app tự lấy title từ OCR/nội dung đã lọc để không render thành `[Gemma4] Bài viết đã lọc`.
- Khi OCR/PDF đọc được file, app giữ snapshot từng trang ở kích thước 640x640 để xem lại bảng/ảnh đúng vị trí trong phần luyện đọc; double click vào ảnh để phóng lớn.
- Các dòng bảng benchmark/dataset dạng nhiều cột số/ký hiệu như `Tool MMLU [11] 57 15,908 4 >90% ✗ ✗ ✗`, `MMLU-Pro`, `GPQA`, `SuperGPQA` được lọc bỏ khỏi PDF/text trước khi tạo bài đọc.
- Đã đối chiếu olmOCR: olmOCR là pipeline OCR/layout mạnh cho PDF/ảnh, hỗ trợ bảng, công thức, handwriting và reading order, nhưng cần Python/server/GPU hoặc remote inference riêng. App single-file/exe hiện chưa nhúng runtime olmOCR; nếu muốn dùng thật cần thêm backend chạy `olmocr` rồi đưa markdown/ảnh về app.
- Câu hỏi luyện đọc nằm trong box/modal, không chiếm vĩnh viễn màn hình đọc.

## Luyện nghe

- Không dùng microphone/browser speech recognition. Không được thêm lại `SpeechRecognition`, `webkitSpeechRecognition`, nút nghe từ microphone, hoặc text yêu cầu quyền microphone.
- Workflow chính: tải MP3/WAV, dán Gemini API key, bấm `MP3/WAV → Transcript` để trích transcript và timestamp trực tiếp từ file audio.
- Không dùng file `.srt`. Gemini tự trả segment với timestamp khi transcribe audio.
- Phần nghe không có dropdown chọn model AI. Gemini là model cố định để trích transcript và tạo/chọn từ vựng cho bài test.
- Từ vựng bài nghe được trích bằng segmentation:
  - Gemini tự tạo segment với timestamp khi transcribe.
  - Nếu không có timestamp, app tự tách transcript thành các segment theo câu/cụm câu.
  - Gemini chọn từ nghe khó/hữu ích trong từng segment; nếu không có API key hoặc Gemini lỗi thì fallback local vẫn chọn từ theo segment.
- Transcript ẩn (hidden textarea), không hiện trực tiếp cho người dùng.
- Có nút "Edit prompt" để chỉnh sửa Gemini prompt cho bài luyện nghe. Prompt mặc định được pre-populate khi mở.
- Có dạng bài:
  - Điền vào chỗ trống: mỗi chỗ trống có ô input inline riêng trong segment tương ứng, đánh số tăng dần toàn bài.
  - Trắc nghiệm.
  - Đúng / Sai: hỏi "Từ X có xuất hiện trong đoạn nghe không?" với các từ thật và từ nhiễu (distractor).
- Không có chọn mức từ vựng dễ/trung bình/khó. Luôn dùng mức trung bình.
- Có điều chỉnh tốc độ phát (playback rate) từ 0.5x đến 2x cho audio player.
- Có điều chỉnh tốc độ TTS từ 0.5x đến 1.5x cho speechSynthesis.
- Nút `▶ timestamp` phát audio đúng đoạn segment và tự dừng khi hết segment (không chạy qua segment tiếp theo).
- Khu vực cloze có max-height scrollable để hiển thị nhiều segment.
- Khi kiểm tra đáp án, nút 🔊 phát lại từ MP3 đúng đoạn chứa từ; fallback TTS nếu không có timestamp.
- Đáp án hiện Cambridge IPA (UK + US) bên cạnh mỗi từ.
- Đáp án đúng/sai có màu khác nhau (acid/pinkx) và spacing rõ ràng.
- Có TTS đọc transcript bằng speechSynthesis của hệ thống, đây là phát lại văn bản, không phải nhận giọng từ microphone.

## Mindmap

- Mindmap là module note cây bằng tab/indentation, render thành sơ đồ node-line.
- Mặc định nên chỉ có một ô topic trung tâm khi khởi tạo.
- Topic là level 1. Các node con là level 2, level 3, ...
- Bố cục chính: layout ngang như mẫu, topic ở bên trái, các nhánh lan sang phải theo thứ tự nội dung từ trên xuống dưới, tránh node trùng nhau.
- Có auto layout để sắp xếp gọn lại theo thứ tự nội dung.
- Có auto trình tự để hiện từng ô một theo thứ tự node, có delay và hiệu ứng riêng cho node vừa xuất hiện.
- Có ẩn level:
  - Không ẩn level.
  - Chỉ hiện topic.
  - Hiện đến level 2/3/4/5.
- Có chọn giao diện nền:
  - Tối neon.
  - Sáng tối giản.
  - Blueprint.
  - Giấy sáng.
- Nhóm điều khiển `Bố cục`, `Ẩn level`, `Giao diện nền` có thể ẩn/hiện bằng icon mắt trên toolbar mindmap.
- `Tự sắp xếp` và `Toàn màn hình` trên toolbar mindmap dùng icon để tiết kiệm diện tích.
- Đã xóa hoàn toàn lựa chọn hình dạng `đám mây`, `viên nang`, `lục giác`, `cloud`, `pill`, `hex`, `data-edit-shape`.
- Node có thể:
  - Click 1 lần để chọn.
  - Double click chuột trái để edit nội dung.
  - Edit note, màu neon, font, cỡ chữ.
  - Delete để xóa node/nhánh đã chọn.
  - Giữ Ctrl và kéo node để di chuyển cả node con.
- Line có thể:
  - Click để chọn.
  - Delete để xóa line và nhánh phía sau.
  - Double click để đổi màu line.
- Line phải tiếp xúc viền node, không chui vào trong node và không bị hở xa.
- Nút `+` thêm node con:
  - Topic có nút cộng ở vị trí 12h phía trên.
  - Node con chỉ có một nút cộng.
  - Vùng nhấn của nút cộng rộng hơn icon để dễ bấm.
- Hidden icon:
  - Icon mắt ẩn/hiện nhánh luôn hiện mờ trên node có con.
  - Click icon thì ẩn nhánh ngay, không chờ hover ra ngoài.
  - Khi mouse gần node hidden khoảng 1-2cm, nhánh có thể hiện lại tạm để thao tác.
- Pan/drag:
  - Scroll chuột zoom in/out.
  - Nếu không click node/icon/line thì giữ chuột để pan màn.
  - Pan không được kích hoạt khi click trong node hoặc trong vùng gần node/icon.
- Có fullscreen mindmap.
- Có Ctrl+Z/Ctrl+Y undo/redo.
- Ctrl+S lưu đè map nếu đã lưu.
- Có lưu/mở/xóa map bằng localStorage.
- Có Gemini Extractor:
  - Nhập URL/PDF/text.
  - Dùng prompt để Gemini đọc nguồn và sinh mindmap dạng tab.
  - Prompt có nút hiện/ẩn để chỉnh.
  - Phải lọc quảng cáo, caption ảnh, newsletter, metadata, menu, bình luận, nội dung râu ria.

## Lý thuyết

- Tab lý thuyết chứa các mẹo tính nhanh dạng card.
- Có/đang cần duy trì các mẹo:
  - Nhân 11.
  - Bình phương số tận cùng là 5.
  - Bình phương số 10-19.
  - Phép chia nhanh.
  - Nhân ma trận.
  - Các mẹo cộng/trừ/nhân/chia tinh thần khác.

## Từ điển và phát âm

- Từ điển dùng trong luyện đọc và luyện gõ.
- Double click từ để hiện nghĩa Anh-Việt.
- IPA/accent nên giống Cambridge theo UK/US.
- Define nên theo phong cách Oxford.
- Có nút loa phát âm UK và US nếu có thể.
- Tooltip từ điển không nên tự ẩn ngay; chỉ ẩn khi click chỗ khác.
- File `C:\Users\Admin\Downloads\Tu Dien Anh Viet , Viet Anh Installer.exe` được kiểm tra là Microsoft Store Installer (`StoreInstaller.exe`), không chứa trực tiếp database `.db/.dict/.txt` có thể bóc ra bằng cách đọc file exe. App hiện có dictionary offline/fallback trong `index.html`; muốn tích hợp đúng dữ liệu của app Store thì cần tìm database sau khi cài app đó trên máy.

## AI và prompt

- Các module có AI nên có lựa chọn model và prompt có thể chỉnh khi cần kiểm tra.
- Mặc định user muốn DeepSeek-R1 cho phần luyện đọc vì độ chính xác.
- Mindmap dùng Gemini API key khi cần đọc PDF/website/text.
- Không hardcode API key mới vào README hoặc code nếu không bắt buộc.

## Chạy app

Mở bản desktop:

```powershell
cd "D:\APP tự chế\Calculator"
.\Mental Math Mastery.exe
```

Chạy web bằng server:

```powershell
cd "D:\APP tự chế\Calculator"
python -m http.server 4173
```

Mở:

```text
http://127.0.0.1:4173/index.html
```

## Build lại EXE

Cách trực tiếp:

```powershell
cd "D:\APP tự chế\Calculator"
iexpress.exe /N "Build Mental Math Mastery.sed"
```

Nếu IExpress không cập nhật do đường dẫn có dấu, build qua thư mục tạm ASCII rồi copy `MentalMathMastery.exe` về `Mental Math Mastery.exe`. Cách này đã được dùng thành công trong các lần build gần nhất.

Sau khi build, nên extract thử EXE và so sánh SHA256 của `index.html` bên trong với file gốc để chắc EXE không lệch bản.

## Kiểm tra nhanh sau khi sửa

Chạy kiểm tra cú pháp JS:

```powershell
node -e "const fs=require('fs');const html=fs.readFileSync('index.html','utf8');const scripts=[...html.matchAll(/<script[^>]*>([\s\S]*?)<\/script>/gi)].map(m=>m[1]);for(const [i,s] of scripts.entries()){new Function(s);console.log('script',i,'ok')}"
```

Các điều kiện quan trọng cần quét lại:

```powershell
rg -n "SpeechRecognition|webkitSpeechRecognition|microphone|File → STT|listeningStt|startListeningStt" .
rg -n "mindmapShape|Đám mây|Mây|Viên nang|Lục giác|cloud|pill|hex|data-edit-shape" index.html
```

Kỳ vọng:

- Không còn nhận giọng từ microphone/browser speech recognition.
- Không còn shape đám mây/viên nang/lục giác trong mindmap.
- Mindmap có `Ẩn level` và `Giao diện nền`.
- Luyện gõ có icon SVG mắt/edit/next.
- Luyện nghe có upload audio và Gemini `MP3/WAV → Transcript` từ file audio với timestamp. Không có nhận giọng từ microphone. Không có SRT.
- Luyện nghe có 3 dạng: điền từ, trắc nghiệm, đúng/sai. Có điều chỉnh tốc độ phát và tốc độ TTS.
