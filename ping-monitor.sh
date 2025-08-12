#!/bin/bash

# 配置参数
TARGET="8.8.8.8"
MONITOR_DIR="$HOME/ping_monitor_logs"  # 日志存储目录
LOG_PREFIX="ping_8.8.8.8"
RETENTION_DAYS=2  # 日志保留天数
CHECK_INTERVAL=1  # 检测间隔（秒）
PID_FILE="$MONITOR_DIR/monitor.pid"   # 进程ID文件

# 初始化函数
init() {
    # 创建监控目录
    mkdir -p "$MONITOR_DIR" || { echo "无法创建目录 $MONITOR_DIR"; exit 1; }
    
    # 记录初始化信息
    echo "[$(date "+%Y-%m-%d %H:%M:%S")] 监控系统初始化 - 目标: $TARGET"
    echo "[$(date "+%Y-%m-%d %H:%M:%S")] 日志目录: $MONITOR_DIR"
    echo "[$(date "+%Y-%m-%d %H:%M:%S")] 日志保留时间: $RETENTION_DAYS 天"
}

# 清理旧日志函数
clean_old_logs() {
    find "$MONITOR_DIR" -name "${LOG_PREFIX}*.log" -type f -mtime +$RETENTION_DAYS -delete
    if [ $? -eq 0 ]; then
        echo "[$(date "+%Y-%m-%d %H:%M:%S")] 已清理 $RETENTION_DAYS 天前的日志" >> "$CURRENT_LOG"
    fi
}

# 主监控函数
monitor() {
    # 每小时创建一个新日志文件，避免单文件过大
    CURRENT_LOG="$MONITOR_DIR/${LOG_PREFIX}_$(date +%Y%m%d_%H).log"
    echo "[$(date "+%Y-%m-%d %H:%M:%S")] 开始监控 $TARGET，日志文件: $CURRENT_LOG" >> "$CURRENT_LOG"
    
    while true; do
        # 检查是否需要切换到新的日志文件（每小时切换）
        NEW_LOG="$MONITOR_DIR/${LOG_PREFIX}_$(date +%Y%m%d_%H).log"
        if [ "$NEW_LOG" != "$CURRENT_LOG" ]; then
            CURRENT_LOG="$NEW_LOG"
            echo "[$(date "+%Y-%m-%d %H:%M:%S")] 切换到新日志文件" >> "$CURRENT_LOG"
            # 每天的第一个小时执行一次日志清理
            if [ "$(date +%H)" = "00" ]; then
                clean_old_logs
            fi
        fi

        # 执行ping检测
        PING_RESULT=$(ping -c 1 -W 1 "$TARGET" 2>/dev/null)
        TIMESTAMP=$(date "+%Y-%m-%d %H:%M:%S")
        
        if [ $? -eq 0 ]; then
            # 提取响应时间
            RESPONSE_TIME=$(echo "$PING_RESULT" | grep -oP 'time=\K\d+\.?\d*')
            echo "[$TIMESTAMP] 成功 | 响应时间: ${RESPONSE_TIME}ms" >> "$CURRENT_LOG"
        else
            echo "[$TIMESTAMP] 失败 | 无响应" >> "$CURRENT_LOG"
        fi

        # 等待指定间隔
        sleep $CHECK_INTERVAL
    done
}

# 启动监控（后台运行）
start_monitor() {
    if [ -f "$PID_FILE" ] && kill -0 $(cat "$PID_FILE") 2>/dev/null; then
        echo "监控已经在运行中，PID: $(cat "$PID_FILE")"
        return 1
    fi
    
    # 使用nohup确保ssh关闭后仍能运行
    nohup "$0" run >> "$MONITOR_DIR/monitor_stdout.log" 2>> "$MONITOR_DIR/monitor_stderr.log" &
    echo $! > "$PID_FILE"
    echo "监控已启动，PID: $(cat "$PID_FILE")"
    echo "日志目录: $MONITOR_DIR"
}

# 停止监控
stop_monitor() {
    if [ -f "$PID_FILE" ] && kill -0 $(cat "$PID_FILE") 2>/dev/null; then
        echo "正在停止监控，PID: $(cat "$PID_FILE")"
        kill $(cat "$PID_FILE")
        rm "$PID_FILE"
        echo "监控已停止"
    else
        echo "监控未在运行"
        return 1
    fi
}

# 查看监控状态
status_monitor() {
    if [ -f "$PID_FILE" ] && kill -0 $(cat "$PID_FILE") 2>/dev/null; then
        echo "监控正在运行，PID: $(cat "$PID_FILE")"
        echo "最近的日志文件: $(ls -t "$MONITOR_DIR"/${LOG_PREFIX}*.log | head -1)"
    else
        echo "监控未在运行"
        return 1
    fi
}

# 显示帮助信息
show_help() {
    echo "用法: $0 [start|stop|status|run|help]"
    echo "  start   - 启动监控（后台运行）"
    echo "  stop    - 停止监控"
    echo "  status  - 查看监控状态"
    echo "  run     - 直接运行监控（前台，不建议手动使用）"
    echo "  help    - 显示帮助信息"
    echo ""
    echo "监控目标: $TARGET"
    echo "日志保留: $RETENTION_DAYS 天"
}

# 主逻辑
case "$1" in
    start)
        init
        start_monitor
        ;;
    stop)
        stop_monitor
        ;;
    status)
        status_monitor
        ;;
    run)
        init
        monitor
        ;;
    help|*)
        show_help
        ;;
esac
