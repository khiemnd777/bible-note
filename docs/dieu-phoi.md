# Điều phối công việc trong Bible Note

Mở thread tại thư mục `src` chứa `pubspec.yaml` và [AGENTS.md](../AGENTS.md). Khi chưa có thư mục gốc Git, hãy bắt đầu tại đây cả khi chỉ sửa một file trong `lib/`. Thread đã mở trước khi cài đặt có thể vẫn dùng danh sách agent cũ.

## Giao việc

1. Lead xác định phạm vi được duyệt, tiêu chí đạt và rủi ro. Giải quyết trực tiếp việc nhỏ. Dùng script cho đối chiếu hàng loạt, chỉ gửi trường hợp cần đánh giá.
2. Chọn vai trò và độ khó cho từng phần theo bảng duy nhất trong [AGENTS.md](../AGENTS.md). Tách phần đọc, sửa và xác minh nếu có ích. Chạy song song khi các phần độc lập. Với nhiệm vụ phụ thuộc hợp đồng, chốt hợp đồng trước khi giao sửa.
3. Gọi đúng vai trò trong [danh sách agent](../.codex/agents/) với model và effort tường minh. Chỉ gửi đường dẫn, ví dụ tối thiểu, việc được phép, tiêu chí và định dạng trả về. Không chuyển lịch sử chat, ghi chú cá nhân hay toàn bộ bản dịch. Tái sử dụng agent đang nắm cùng việc khi mức đã chọn vẫn phù hợp.
4. Lead đối chiếu bằng chứng, giải quyết phát hiện và chạy kiểm tra tích hợp. Khi có giao việc, ghi gọn vai trò, model/effort đã yêu cầu, kết quả và giới hạn kiểm chứng. Nêu rõ nếu thiếu review độc lập hoặc cần người dùng duyệt giai đoạn sau.

### Ví dụ

| Tình huống | Cách xử lý |
| --- | --- |
| Sửa một lỗi chính tả trong hướng dẫn | Lead tự sửa và đọc lại. |
| Đã có tiêu chí chia đoạn, cần kiểm thử hồi quy khi đổi cỡ chữ | Tester kiểm tra nhóm câu ở mức trung bình. Chỉ thêm UI Tester khi cần quan sát màn hình và thao tác. |
| Đề xuất đổi cách lưu mốc ghi chú trên văn bản đã có dữ liệu | Phân tích tác động ở mức phức tạp. Khi được duyệt triển khai, cần kiểm thử nâng cấp trên dữ liệu giả và review độc lập. |

Ví dụ tham số cho một lần giao kiểm thử đơn giản, với `task_name` riêng cho phần việc.

```json
{
  "task_name": "kiem_tra_nhom_cau",
  "agent_type": "bn-tester",
  "fork_turns": "none",
  "model": "gpt-6-luna",
  "reasoning_effort": "low",
  "message": "Chỉ đọc ví dụ [1] [2,3,4,5] [6]. Kiểm tra câu 2–5 cùng đoạn và câu 6 mở đoạn mới. Trả kết quả kèm lý do. Không dùng thiết bị hay sửa file."
}
```

## Giới hạn và dự phòng

- Theo [hướng dẫn subagents](https://learn.chatgpt.com/docs/agent-configuration/subagents), model và effort cố định trong TOML có ưu tiên cao hơn tham số giao việc. Vì vậy 7 file định nghĩa trách nhiệm, còn Lead chọn cấu hình theo bảng. Quy tắc chỉ đọc của reviewer là hướng dẫn hành vi. Sandbox và quyền sử dụng công cụ kế thừa phiên chính.
- Khi tên vai trò chưa được nạp, ưu tiên mở phiên mới tại gốc dự án cho lần làm việc sau. Trong phiên hiện tại, nếu công cụ cho phép chọn model và effort, dùng agent chuẩn phù hợp, kèm chỉ dẫn từ đúng file TOML. Báo rõ cách dự phòng đã dùng.
- Nếu thiếu model, mức suy luận hoặc công cụ điều phối, kiểm tra danh mục khả dụng. Lead xử lý tuần tự phần an toàn trong phạm vi đã duyệt và báo giới hạn. Không ngầm đổi model, mở rộng quyền hoặc tự xác nhận review độc lập. Nếu cần review độc lập, giữ bước đó ở trạng thái chờ người khác kiểm tra.

## Kiểm tra sau khi đổi cấu hình

Với Python 3.11+ và Codex CLI, chạy tại gốc dự án.

```sh
python3 tool/check_agent_workflow.py
python3 tool/check_agent_workflow.py --discovery
```

Lệnh đầu kiểm tra TOML và 21 lựa chọn theo danh mục đi kèm CLI. Lệnh sau còn kiểm tra [hướng dẫn dự án](https://learn.chatgpt.com/docs/agent-configuration/agents-md) và danh sách vai trò trong prompt mới. Chỉ chạy khi thiết lập hoặc điều tra lỗi. Các lệnh không gọi model và không xác minh quyền sử dụng từng model của tài khoản.
