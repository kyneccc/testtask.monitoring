#!/bin/bash

set -euo pipefail

#  Need Variables
PROCESS_NAME="test"
STATE_FILE="/var/run/${PROCESS_NAME}_last_pid"
LOGFILE="/var/log/monitoring.log"
MONITORING_URL="https://test.com/monitoring/test/api  "
PID=$(pgrep -x "$PROCESS_NAME" || true)

# Functions
log() {
    local msg="$1"
    echo "$(date '+%Y-%m-%d %H:%M:%S') | $msg" >> "$LOGFILE"
}

# Проверка прав на запись в директорию лога
if [[ ! -w "$(dirname "$LOGFILE")" ]]; then
    echo "ERROR: No write permission for log directory" >&2
    exit 1
fi

# Проверка, установлен ли curl
if ! command -v curl &> /dev/null; then
    log "ERROR: curl not found in PATH"
    echo "ERROR: curl not found in PATH" >&2
    exit 1
fi
# Основная часть скрипта
if [[ -z "$PID" ]]; then
    log "WARNING: Process $PROCESS_NAME is not running"
    exit 0
else
    # Проверяем, был ли процесс ранее запущен (файл состояния существует)
    if [[ -f "$STATE_FILE" ]]; then
        LAST_PID=$(cat "$STATE_FILE") # Читаем из STATE_FILE
        if [[ "$LAST_PID" != "$PID" ]]; then
            log "INFO: Process '$PROCESS_NAME' restarted (new PID: $PID)"
        fi
    else
        log "INFO: Process $PROCESS_NAME started (PID: $PID)"
    fi

    # Записываем PID новго процесса  в файл состояния
    echo "$PID" > "$STATE_FILE" # Записываем в STATE_FILE

    # "Cтучимся" к мониторингу
    if ! curl -fsSk -m 5 "$MONITORING_URL" > /dev/null 2>&1; then
        log "ERROR: API unreachable ($MONITORING_URL)" # Исправлено имя переменной
    fi
fi
