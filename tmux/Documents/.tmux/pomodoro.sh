#!/usr/bin/env bash
# Sử dụng 'set -eu' để an toàn và tương thích cao hơn nếu gọi nhầm shell
set -eu

OS="$(uname)"
play_sound() {
    # Sử dụng đường dẫn chuẩn xác tới file của bạn trên Ubuntu
    local file="$HOME/Documents/.tmux/Ringing.mp3"
    
    if [ -f "$file" ]; then
        if [ "$OS" = "Darwin" ]; then
            afplay "$file" &
        else
            # Thử paplay trước, nếu không được hãy đổi chữ paplay thành mpg123 -q
            paplay "$file" 2>/dev/null &
        fi
    fi
}

STATE_FILE="$HOME/.cache/pomo.json"
ALERT_FILE="$HOME/.cache/pomo_alerted"
mkdir -p "$(dirname "$STATE_FILE")"

# --- KHỞI TẠO POMODORO ---
if [ $# -eq 3 ]; then
  SESSIONS=$1
  WORK_MIN=$2
  BREAK_MIN=$3

  jq -n \
    --argjson sessions "$SESSIONS" \
    --argjson work "$((WORK_MIN * 60))" \
    --argjson break "$((BREAK_MIN * 60))" \
    --argjson current 1 \
    --arg mode "work" \
    --argjson start "$(date +%s)" \
    '{sessions: $sessions, work: $work, break: $break, current: $current, mode: $mode, start: $start}' > "$STATE_FILE"

  rm -f "$ALERT_FILE"
  tmux display-message "👨‍💻 Started $SESSIONS sessions ($WORK_MIN / $BREAK_MIN min)"
  exit 0
fi

# --- DỪNG POMODORO ---
if [ "${1:-}" = "stop" ]; then
  rm -f "$STATE_FILE" "$ALERT_FILE"
  tmux display-message "Pomodoro stopped"
  exit 0
fi

# --- KIỂM TRA TRẠNG THÁI ---
if [ ! -f "$STATE_FILE" ]; then
  echo ""
  exit 0
fi

mode=$(jq -r .mode "$STATE_FILE")
start=$(jq -r .start "$STATE_FILE")
sessions=$(jq -r .sessions "$STATE_FILE")
current=$(jq -r .current "$STATE_FILE")
duration=$(jq -r ".\"$mode\"" "$STATE_FILE")

now=$(date +%s)
remaining=$((start + duration - now))

# --- XỬ LÝ KHI HẾT GIỜ (TỰ ĐỘNG CHUYỂN HIỆP) ---
if [ "$remaining" -le 0 ]; then
  rm -f "$ALERT_FILE" # Xóa file alert ngay để hiệp mới sẵn sàng reo chuông
  
  if [ "$mode" = "work" ]; then
    jq --arg mode "break" --argjson start "$(date +%s)" '.mode=$mode | .start=$start' "$STATE_FILE" > "$STATE_FILE.tmp" && mv "$STATE_FILE.tmp" "$STATE_FILE"
    tmux display-message "☕ Break #$current started"
    # Cập nhật lại biến để in ra màn hình ngay lập tức, không bị trống hình 1 giây
    mode="break"
    remaining=$(jq -r .break "$STATE_FILE")
  else
    next=$((current + 1))
    if [ "$next" -gt "$sessions" ]; then
      tmux display-message "✅ All sessions done!"
      rm -f "$STATE_FILE"
      echo "✅ Done"
      exit 0
    fi
    jq --arg mode "work" --argjson start "$(date +%s)" --argjson current "$next" '.mode=$mode | .start=$start | .current=$current' "$STATE_FILE" > "$STATE_FILE.tmp" && mv "$STATE_FILE.tmp" "$STATE_FILE"
    tmux display-message "󱫠 Work #$next started"
    mode="work"
    current=$next
    remaining=$(jq -r .work "$STATE_FILE")
  fi
fi

# --- CẢNH BÁO ÂM THANH (10 GIÂY CUỐI) ---
if [ "$remaining" -le 10 ] && [ "$remaining" -gt 0 ] && [ ! -f "$ALERT_FILE" ]; then
    touch "$ALERT_FILE"
    play_sound
fi

# --- IN KẾT QUẢ RA THANH STATUS BAR ---
m=$((remaining / 60))
s=$((remaining % 60))

if [ "$mode" = "work" ]; then
    icon="👨‍💻"
    color="#f38ba8"  # Flamingo
else
    icon="🛌"
    color="#a6e3a1"  # Green
fi

# Icon có nền riêng, thời gian có nền Mantle giống RAM
printf '#[fg=#11111b,bg=%s,bold] %s #[fg=#cdd6f4,bg=#181825,nobold] %d/%d %02d:%02d ' \
    "$color" "$icon" "$current" "$sessions" "$m" "$s"
