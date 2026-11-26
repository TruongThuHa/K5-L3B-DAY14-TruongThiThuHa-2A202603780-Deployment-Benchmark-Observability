"""Exercise 7.3 — thêm 2 tài liệu vào KNOWLEDGE_BASE để agent v2 trả lời đúng scaling-03 và security-02."""
import sys
from pathlib import Path

path = Path(sys.argv[1])
src = path.read_text(encoding="utf-8")
if '(["jwt"],' in src:
    print("KNOWLEDGE_BASE đã có bản sửa — bỏ qua")
    sys.exit(0)
anchor = '     "bạn chỉ cần cung cấp image và biến môi trường."),\n]'
addition = '''     "bạn chỉ cần cung cấp image và biến môi trường."),
    (["hpa", "kubernetes", "autoscal"],
     "Kubernetes HPA (Horizontal Pod Autoscaler) scale số pod dựa trên CPU, memory "
     "hoặc custom metrics như RPS hay độ dài hàng đợi."),
    (["jwt"],
     "API key là chuỗi bí mật cố định, không tự hết hạn. JWT là token có chữ ký số, chứa "
     "thông tin user và thời điểm hết hạn; server xác minh chữ ký mà không cần tra database."),
]'''
if src.count(anchor) != 1:
    sys.exit("❌ Không tìm thấy chỗ chèn trong KNOWLEDGE_BASE — báo Claude")
path.write_text(src.replace(anchor, addition), encoding="utf-8")
print("✅ Đã thêm 2 tài liệu (HPA, JWT) vào KNOWLEDGE_BASE")
