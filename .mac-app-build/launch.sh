#!/bin/bash
# Launcher for this Mac only. The project stays at its real path;
# this app just starts it and opens the browser.
PROJECT="/Users/maomao/my-deck"
PORT=5173
URL="http://localhost:${PORT}/"
SUPPORT="$HOME/Library/Application Support/My Deck"
LOG_DIR="$HOME/Library/Logs/My Deck"
PIDFILE="$SUPPORT/dev.pid"
OWNERSHIP="$SUPPORT/ownership"
LOG="$LOG_DIR/dev.log"

mkdir -p "$SUPPORT" "$LOG_DIR"

fail() {
  echo "$1" >&2
  exit 1
}

notify() {
  /usr/bin/osascript -e "display notification \"$2\" with title \"$1\"" >/dev/null 2>&1 || true
}

load_node() {
  unset npm_config_devdir NPM_CONFIG_DEVDIR
  export NVM_DIR="$HOME/.nvm"
  if [ -s "$NVM_DIR/nvm.sh" ]; then
    # shellcheck disable=SC1091
    . "$NVM_DIR/nvm.sh" --no-use
    nvm use --silent default >/dev/null 2>&1 || nvm use default >/dev/null 2>&1 || true
  fi
  if ! command -v npm >/dev/null 2>&1; then
    if [ -x "$HOME/.nvm/versions/node/v24.11.1/bin/npm" ]; then
      export PATH="$HOME/.nvm/versions/node/v24.11.1/bin:$PATH"
    fi
  fi
  if ! command -v npm >/dev/null 2>&1; then
    export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"
  fi
  hash -r 2>/dev/null || true
}

port_open() {
  /usr/sbin/lsof -nP -iTCP:"$PORT" -sTCP:LISTEN >/dev/null 2>&1
}

owned_process_alive() {
  [ -f "$PIDFILE" ] || return 1
  local pid
  pid=$(cat "$PIDFILE" 2>/dev/null || true)
  [ -n "${pid:-}" ] || return 1
  kill -0 "$pid" 2>/dev/null
}

kill_tree() {
  local pid="$1" child
  [ -n "$pid" ] || return 0
  while IFS= read -r child; do
    [ -n "$child" ] || continue
    kill_tree "$child"
  done < <(pgrep -P "$pid" 2>/dev/null || true)
  kill -TERM "$pid" 2>/dev/null || true
}

stop_owned() {
  if [ ! -f "$OWNERSHIP" ] || [ "$(cat "$OWNERSHIP" 2>/dev/null)" != "owned" ]; then
    return 0
  fi
  if [ -f "$PIDFILE" ]; then
    local pid pgid
    pid=$(cat "$PIDFILE" 2>/dev/null || true)
    if [ -n "${pid:-}" ]; then
      pgid=$(ps -o pgid= -p "$pid" 2>/dev/null | tr -d ' ')
      # Only signal the group when this process is its leader, so a stray
      # id cannot take down an unrelated session.
      if [ -n "${pgid:-}" ] && [ "$pgid" = "$pid" ]; then
        kill -TERM -"$pgid" 2>/dev/null || true
        sleep 0.4
        kill -KILL -"$pgid" 2>/dev/null || true
      else
        kill_tree "$pid"
        sleep 0.3
        kill -KILL "$pid" 2>/dev/null || true
      fi
    fi
  fi
  rm -f "$PIDFILE" "$OWNERSHIP"
}

rotate_log() {
  if [ -f "$LOG" ]; then
    local size
    size=$(stat -f %z "$LOG" 2>/dev/null || echo 0)
    if [ "$size" -gt 5000000 ]; then
      mv "$LOG" "$LOG.1"
    fi
  fi
}

cmd="${1:-}"
case "$cmd" in
  start)
    if [ ! -d "$PROJECT" ]; then
      fail "找不到專案資料夾：$PROJECT"
    fi
    if port_open; then
      if owned_process_alive; then
        echo "owned" > "$OWNERSHIP"
        notify "My Deck" "已用瀏覽器開啟。從 Dock 結束 App 會關掉伺服器。"
      else
        rm -f "$PIDFILE"
        echo "external" > "$OWNERSHIP"
        notify "My Deck" "伺服器已在運行，已用瀏覽器開啟。結束 App 不會關掉它。"
      fi
      /usr/bin/open "$URL"
      exit 0
    fi
    if [ ! -d "$PROJECT/node_modules" ]; then
      fail "找不到 node_modules。請先在專案資料夾執行 npm install。"
    fi
    load_node
    if ! command -v npm >/dev/null 2>&1; then
      fail "找不到 npm。請確認這台電腦已用 nvm 安裝 Node。"
    fi
    rotate_log
    {
      echo "----- $(date '+%Y-%m-%d %H:%M:%S') start -----"
      command -v npm
      npm -v
      node -v
    } >>"$LOG" 2>&1
    cd "$PROJECT" || fail "無法進入 $PROJECT"
    set -m
    nohup npm run dev >>"$LOG" 2>&1 &
    npid=$!
    echo "$npid" > "$PIDFILE"
    echo "owned" > "$OWNERSHIP"
    disown "$npid" 2>/dev/null || true
    for _ in $(seq 1 90); do
      if port_open; then
        /usr/bin/open "$URL"
        notify "My Deck" "已用瀏覽器開啟。從 Dock 結束 App 會關掉伺服器。"
        exit 0
      fi
      if ! kill -0 "$npid" 2>/dev/null; then
        echo "external" > "$OWNERSHIP"
        rm -f "$PIDFILE"
        fail "開發伺服器啟動失敗。日誌：$LOG"
      fi
      sleep 1
    done
    echo "owned" > "$OWNERSHIP"
    stop_owned
    fail "超過 90 秒伺服器還沒就緒。日誌：$LOG"
    ;;
  stop)
    stop_owned
    exit 0
    ;;
  *)
    fail "usage: launch.sh start|stop"
    ;;
esac
