#!/bin/bash

# 一键安装并启动监控脚本
echo "正在安装8.8.8.8监控脚本..."

# 创建目录
mkdir -p "$HOME/ping_monitor"
cd "$HOME/ping_monitor" || exit 1

# 下载监控脚本（假设已上传到GitHub，这里替换为实际的raw链接）
echo "正在下载监控脚本..."
wget -q -O ping-monitor.sh https://raw.githubusercontent.com/yourusername/yourrepo/main/ping-monitor.sh || {
    echo "下载脚本失败，请检查网络连接或GitHub地址"
    exit 1
}

# 设置执行权限
chmod +x ping-monitor.sh

# 启动监控
echo "启动监控服务..."
./ping-monitor.sh start

echo "安装完成！"
echo "查看状态: $HOME/ping_monitor/ping-monitor.sh status"
echo "停止监控: $HOME/ping_monitor/ping-monitor.sh stop"
