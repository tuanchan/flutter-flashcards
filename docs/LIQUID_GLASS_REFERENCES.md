# Tham khảo giao diện Liquid Glass

## Source code ứng dụng Flutter

- [Wanderlust](https://github.com/sdegenaar/liquid_glass_widgets/tree/main/example/showcase)
- [Apple Messages Clone](https://github.com/sdegenaar/liquid_glass_widgets/tree/main/example/lib/apple_messages)
- [Apple News Clone](https://github.com/sdegenaar/liquid_glass_widgets/tree/main/example/lib/apple_news)
- [OpenTranscribe](https://github.com/theiskaa/opentranscribe)
- [Meloplay](https://github.com/ShokhrukhbekYuldoshev/Meloplay)
- [Chameleon](https://github.com/souravkaushik-dev/chameleon)

## Thư viện Flutter

Ưu tiên **Liquid Glass Widgets**. App tích hợp phiên bản 1.25.0.

- Liquid Glass Widgets: [GitHub](https://github.com/sdegenaar/liquid_glass_widgets), [pub.dev](https://pub.dev/packages/liquid_glass_widgets)
- [Liquid Glass Renderer](https://pub.dev/packages/liquid_glass_renderer)
- [Native Liquid Glass](https://github.com/tienanh306201z/native_liquid_glass)
- [Liquid Glass Easy](https://github.com/AhmeedGamil/liquid_glass_easy)

## Thiết kế Apple

- [Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/)
- [Liquid Glass](https://developer.apple.com/documentation/technologyoverviews/liquid-glass)

## Tích hợp trong app

Trong Cài đặt → Liquid Glass, chọn Trắng/Đen và bật/tắt Liquid Glass.
Các lựa chọn được lưu vào `appearance.themeMode` và `appearance.liquidGlass`.
Ảnh logo header chỉ đảo RGB ở chế độ trắng, giữ nguyên alpha và file nguồn.
Nền trắng dùng pastel mesh tĩnh với `#F5F7FF`, `#DCE8FF`, `#E5DEFA`,
`#FCE4EC`, `#FFF8ED`, kể cả khi tắt kính.
Các trang dùng chung bề mặt, màu chữ và icon thích ứng; không đổi màu ảnh học,
không thay đổi dữ liệu hay logic nhận diện/tạo ảnh.

Windows dùng mức `GlassQuality.standard` theo cơ chế hỗ trợ desktop của thư viện.
Chế độ đen giữ nền app đen thuần, không dùng nền chuyển sắc xanh.
Popup và dropdown dùng màu thích ứng và blur khi bật kính; ô nhập dùng cùng bảng màu.
Ảnh logo làm nền card học phần được đảo màu ở chế độ trắng thay vì phủ đen.
Chưa kiểm thử giao diện hoặc hiệu năng trên thiết bị.
