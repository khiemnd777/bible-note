# Bible Note · BN-TEAM

Chỉ áp dụng cho Ghi Chú Kinh Thánh. Trao đổi bằng tiếng Việt. Tôn trọng phạm vi phân tích, triển khai và từng giai đoạn đã duyệt. Không tự chuyển giai đoạn.

## Điều phối

Phiên chính làm Lead. Việc nhỏ, rõ, ít rủi ro thì tự xử lý. Dùng script cho kiểm tra lặp và dữ liệu lớn. Chỉ giao phần việc có lợi khi tách hoặc cần kiểm tra độc lập. Không gọi cả đội theo mặc định.

Chọn độ khó **từng phần việc** theo mức cao nhất phù hợp. Đơn giản khi tiêu chí rõ, thay đổi cục bộ và dễ hoàn tác. Trung bình khi có nhiều trạng thái, tích hợp trong một luồng hoặc cần kiểm thử hồi quy. Phức tạp khi mơ hồ ảnh hưởng nghiệp vụ, xuyên nhiều module, có nguy cơ mất dữ liệu hoặc lộ thông tin.

| Agent | Đơn giản | Trung bình | Phức tạp |
| --- | --- | --- | --- |
| bn-ba | Luna/low | Sol/medium | Astra/high |
| bn-architect | Sol/low | Astra/medium | Astra/high |
| bn-coder | Luna/medium | Sol/medium | Astra/high |
| bn-tester | Luna/low | Sol/medium | Astra/high |
| bn-ui-tester | Terra/low | Terra/medium | Terra/high |
| bn-reviewer | Sol/low | Sol/high | Astra/high |
| bn-security-reviewer | Sol/medium | Astra/high | Astra/xhigh |

Luna = `gpt-6-luna`, Sol = `gpt-6.2-sol`, Terra = `gpt-6.1-terra`, Astra = `gpt-6.3-astra`.

- Khi gọi `spawn_agent`, đặt `agent_type` theo dòng, `fork_turns="none"`, `model` bằng ID đầy đủ và `reasoning_effort` theo ô. Không để kế thừa mặc định. Chỉ nâng mức khi rủi ro tăng hoặc có bằng chứng mức cũ chưa đủ. Nêu lý do khi dùng `xhigh` trở lên.
- Chỉ gửi mục tiêu, đầu vào cần thiết, phạm vi file, điều cấm và tiêu chí đạt. Giao phạm vi sửa riêng cho từng agent. Quyền thực tế kế thừa phiên chính. Agent con không giao việc tiếp. Nếu thiếu vai trò, model hoặc tham số, xem [cách xử lý](docs/dieu-phoi.md).
- Việc rủi ro cao cần người hoặc agent khác tác giả review độc lập. Lead giải quyết bất đồng, kiểm tra tích hợp, báo kết quả thực tế và phần chưa xác minh. Không coi tự kiểm tra là review độc lập.

## Mốc kiểm tra

Xem [README](README.md) và [nguồn bản dịch](docs/nguon-ban-dich.md) khi liên quan. VIE1934 là mặc định. Tách bố cục khỏi văn bản. Bảo toàn bản dịch, phiên bản, câu và khoảng UTF-16 của ghi chú, vùng tô.

Chọn theo phạm vi thay đổi — `flutter analyze --no-pub`, `flutter test --no-pub`, `python3 -m unittest discover -s tool -p 'test_*.py'`. Chỉ chạy kiểm thử tích hợp trên thiết bị thử riêng. Kiểm tra cấu hình bằng `python3 tool/check_agent_workflow.py`.
