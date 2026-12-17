# israce — IOSurface notify UAF probe cho iPhone 15 Pro Max / iOS 27.0.1

**Không phải jailbreak.** Đây là app nghiên cứu để tái hiện ứng viên UAF
**CVE-2026-112477** trên **iPhone 15 Pro Max (iPhone16,2, A17 Pro), iOS 27.0.1 (24A446)**.

Nguồn: harness `harness/israce/main.panic.m` của **Kimi-2011/ios27-iosurface-uaf**
(https://github.com/Kimi-2011/ios27-iosurface-uaf) — viết cho iPhone 17 Pro Max /
iPhone18,2. Ở đây chỉ thay đổi nhỏ: ghi kết quả vào **Documents** (để lấy qua Files app)
thay vì tmp, thêm Info.plist + build script + GitHub Actions.

## Nó làm gì

- **v1.1 — oracle P2 (kiểu Tims-Cooked)**: mở connection riêng → register key → `IOServiceClose` → mở
  8 connection mới, register lại cùng key. Nếu trả `0xE00002C9` (duplicate) ⇒ notify node **sống sót
  teardown** (không cần trigger, không gây panic). Kết quả ghi `[oracle]` trong `israce.log` +
  một dòng `oracle` trong `israce.ndjson`.
- Sau đó chạy trigger Kimi: mở `IOSurfaceRoot`, gọi selector **17 (0x11, set surface notify)** bằng
  `IOConnectCallAsyncMethod` với `reference` + struct 24 B, tạo IOSurface, chạy nhiều
  thread `IOSurfaceLock/Unlock`, rồi **`IOServiceClose`** + `CFRelease(surface)` trong vòng lặp
  (logic harness Kimi: `kWatchdog=26s`, lặp các case shape/variant).
- Trên iPhone 17 Pro Max của Kimi, cách này gây **4/4 kernel panic** (`Kernel tag check fault`
  tại `node->owner + 0xd8`), vì 27.2 mới thêm cờ `+0xf1` chặn re-register sau teardown.
- **A17 Pro (iPhone 15 Pro Max) không có kMTE** — có thể không panic dù UAF xảy ra. Vì vậy
  cần xem cả `israce.ndjson` (dòng `begin` không có `end`), `israce.log`, và `panic-full-*.ips`
  (nếu có).

## Lấy kết quả (sau khi chạy)

- App bật `UIFileSharingEnabled` → **Files app → On My iPhone → israce**:
  - `israce.ndjson` — log từng case (begin/end). Dòng `begin` không có `end` = hit/panic nghi vấn.
  - `israce.log` — log chữ.
- Hoặc bằng máy tính: `xcrun devicectl device copy from --device <UDID> --domain-type appDataContainer --domain-identifier com.research.a17pro.israce --source Documents/israce.ndjson --destination .`
- Nếu có panic: Settings → Privacy & Security → Analytics & Improvements → Analytics Data →
  `panic-full-*.ips` (hoặc `idevicecrashreport -e ./crash`). Gửi lại file + vài dòng
  `israce.log`.

## Cài đặt

IPA build ra là **unsigned**. Ký bằng Apple ID của bạn (AltStore / SideStore / Sideloadly /
Impactor; free cert 7 ngày). Không cần entitlement đặc biệt. Trong app bấm mở; nó tự chạy,
tự exit sau ~26 s (hoặc panic → reboot).

**Chỉ dùng trên thiết bị của bạn; tốt nhất là máy thử thứ hai.** 27.0.1 đã unsigned:
panic/reboot rủi ro, restore lên 27.3 sẽ mất cửa. Backup trước.

## Build

- Tự động: đẩy repo lên GitHub → Actions → `build-unsigned-ipa` → artifact
  `israce-unsigned-ipa`.
- Thủ công trên macOS có Xcode: `bash build.sh`.

## Credit / license

- Harness gốc: Kimi-2011, `ios27-iosurface-uaf` (công khai trên GitHub, chưa có license rõ ràng).
- Ghi chú kỹ thuật: `ramonburf/Tims-Cooked` (phân tích ABI selector 0x11/0x12, ceiling),
  `AzozzALFiras/iOS-Research` (bản đồ IOSurface UAF/kread chưa được kiểm chứng).
- Chỉ cho nghiên cứu bảo mật; không bảo hành; tự chịu trách nhiệm.
