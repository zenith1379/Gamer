# Mental Math Mastery - Flutter iOS App

Ứng dụng luyện tính nhẩm, phản xạ bấm ô và nghe điền từ, tối ưu cho iPhone 12 Pro Max.

## Tính năng

| # | Tính năng | Mô tả |
|---|-----------|-------|
| 1 | **Tính nhanh** | 3 cấp độ × 3 chế độ × 7 phép tính × 3 dạng trả lời |
| 2 | **Bấm ô** | Game phản xạ bấm nút neon xuất hiện ngẫu nhiên |
| 3 | **Luyện nghe** | Nghe audio → điền từ vào chỗ trống, TTS/STT |

## Yêu cầu

- **macOS** (Monterey 12+ khuyến nghị)
- **Xcode 15+** (tải từ Mac App Store)
- **Flutter SDK 3.7+**
- **CocoaPods**
- **Apple Developer Account** (miễn phí hoặc $99/năm)

## Cài đặt trên Mac

### 1. Cài Flutter

```bash
# Cài qua Homebrew (khuyến nghị)
brew install flutter

# Hoặc tải trực tiếp từ flutter.dev
# https://docs.flutter.dev/get-started/install/macos

# Kiểm tra cài đặt
flutter doctor
```

### 2. Cài Xcode

```bash
# Tải Xcode từ Mac App Store, sau đó:
sudo xcode-select --install
sudo xcodebuild -license accept

# Cài CocoaPods
sudo gem install cocoapods
```

### 3. Clone và chạy

```bash
# Clone repo
git clone <URL_REPO>
cd mobile_calculator

# Tạo platform files (BẮT BUỘC nếu clone lần đầu)
flutter create --org com.mentalmathmastery .

# Cài dependencies
flutter pub get

# Cài iOS pods
cd ios && pod install && cd ..
```

### 4. Cấu hình quyền iOS

Mở file `ios/Runner/Info.plist` và thêm quyền truy cập thư viện nhạc nếu cần chọn file nghe luyện tập:

```xml
<key>NSAppleMusicUsageDescription</key>
<string>Ứng dụng cần truy cập thư viện nhạc để chọn file nghe luyện tập</string>
```

### 5. Cấu hình Signing trong Xcode

```bash
# Mở project trong Xcode
open ios/Runner.xcworkspace
```

Trong Xcode:
1. Chọn **Runner** ở sidebar trái
2. Chọn tab **Signing & Capabilities**
3. ✅ Tick **Automatically manage signing**
4. **Team**: Chọn team từ tài khoản Apple Developer
5. **Bundle Identifier**: Đổi thành `com.yourname.mentalmathmastery`
6. **Deployment Target**: Chọn iOS 16.0 trở lên

### 6. Kết nối iPhone

1. Cắm iPhone vào Mac qua cáp USB-C/Lightning
2. Trên iPhone bấm **Trust This Computer** → nhập passcode
3. Vào **Settings → Privacy & Security → Developer Mode** → **BẬT**
4. Restart iPhone nếu được yêu cầu

### 7. Build và chạy

```bash
# Liệt kê thiết bị
flutter devices

# Chạy trên iPhone (thay <device-id> bằng ID thực)
flutter run -d <device-id>

# Hoặc chạy từ Xcode: bấm nút ▶ Play
```

### 8. Trust Developer Certificate (lần đầu)

Trên iPhone:
1. Vào **Settings → General → VPN & Device Management**
2. Bấm vào tên developer
3. Bấm **Trust "..."**

## Troubleshooting

| Lỗi | Giải pháp |
|-----|-----------|
| `No provisioning profile` | Mở Xcode → Signing & Capabilities → chọn Team |
| `flutter: command not found` | Thêm Flutter vào PATH: `export PATH="$HOME/flutter/bin:$PATH"` |
| `CocoaPods not installed` | `sudo gem install cocoapods` |
| `Xcode version not supported` | Cập nhật Xcode từ Mac App Store |
| `Device not found` | Kiểm tra USB, bấm Trust trên iPhone, bật Developer Mode |

## Cấu trúc project

```
lib/
├── main.dart                          # Entry point
├── theme/
│   └── app_theme.dart                 # Dark cyberpunk theme
├── screens/
│   ├── home_screen.dart               # Bottom navigation
│   ├── math/
│   │   ├── math_setup_screen.dart     # Cấu hình game tính nhanh
│   │   └── math_play_screen.dart      # Gameplay tính nhanh
│   ├── target/
│   │   └── target_game_screen.dart    # Game bấm ô phản xạ
│   └── listening/
│       └── listening_screen.dart      # Luyện nghe điền từ
├── services/
│   ├── math_engine.dart               # Logic tạo câu hỏi
│   └── audio_service.dart             # Sound effects & music
└── widgets/
    ├── glass_card.dart                # Glassmorphism card
    ├── neon_button.dart               # Neon-glow buttons
    └── stat_card.dart                 # Stats display cards
```

## License

MIT
