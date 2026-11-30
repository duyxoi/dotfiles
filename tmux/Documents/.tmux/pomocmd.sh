set -e

INPUT="${1:-}" # Thêm mặc định trống ở đây để tránh lỗi nếu không nhập gì
DEFAULT_WORK=5
DEFAULT_BREAK=1
DEFAULT_SESS=3

# Thay thế dấu phẩy thành dấu cách
INPUT="${INPUT//,/ }"

# Bọc dấu ngoặc kép quanh "$INPUT" để an toàn tuyệt đối
read -r SESS WORK BREAK <<< "$INPUT"

# Nếu biến trống thì lấy giá trị mặc định
SESS=${SESS:-$DEFAULT_SESS}
WORK=${WORK:-$DEFAULT_WORK}
BREAK=${BREAK:-$DEFAULT_BREAK}

# Gọi script gốc chạy ngầm
bash ~/Documents/.tmux/pomodoro.sh "$SESS" "$WORK" "$BREAK"
