#!/bin/bash

# Planning Poker 快速部署脚本
# 使用Docker Compose进行部署

set -e

echo "🚀 Planning Poker 快速部署脚本"
echo "================================="

# 检查Docker和Docker Compose
if ! command -v docker &> /dev/null; then
    echo "❌ Docker 未安装，请先安装 Docker"
    exit 1
fi

if ! command -v docker-compose &> /dev/null; then
    echo "❌ Docker Compose 未安装，请先安装 Docker Compose"
    exit 1
fi

# 检查Flutter
if ! command -v flutter &> /dev/null; then
    echo "❌ Flutter 未安装，请先安装 Flutter SDK"
    exit 1
fi

echo "✅ 环境检查通过"

# 创建环境变量文件
if [ ! -f "planning_poker_backend/.env" ]; then
    echo "📝 创建环境配置文件..."
    cp planning_poker_backend/env_template.txt planning_poker_backend/.env
    echo "⚠️  请编辑 planning_poker_backend/.env 文件，修改数据库密码等配置"
    read -p "按回车键继续..."
fi

# 构建Flutter Web应用
echo "🔨 构建 Flutter Web 应用..."
cd scrum_poker_app
flutter build web --release
cd ..

echo "✅ Flutter 应用构建完成"

# 停止现有容器
echo "🛑 停止现有容器..."
docker-compose down

# 构建并启动服务
echo "🏗️  构建并启动服务..."
docker-compose up --build -d

# 等待服务启动
echo "⏳ 等待服务启动..."
sleep 10

# 健康检查
echo "🔍 检查服务状态..."

# 检查MySQL
if docker-compose exec mysql mysqladmin ping -h"localhost" --silent; then
    echo "✅ MySQL 数据库运行正常"
else
    echo "❌ MySQL 数据库连接失败"
fi

# 检查后端API
if curl -f http://localhost:8000/health &> /dev/null; then
    echo "✅ FastAPI 后端运行正常"
else
    echo "❌ FastAPI 后端连接失败"
fi

# 检查Nginx
if curl -f http://localhost/health &> /dev/null; then
    echo "✅ Nginx 前端运行正常"
else
    echo "❌ Nginx 前端连接失败"
fi

echo ""
echo "🎉 部署完成！"
echo "================================="
echo "📱 前端地址: http://localhost"
echo "📊 API文档: http://localhost/api/docs"
echo "🔧 健康检查: http://localhost/health"
echo ""
echo "📋 管理命令:"
echo "  查看日志: docker-compose logs -f"
echo "  停止服务: docker-compose down"
echo "  重启服务: docker-compose restart"
echo ""

# 显示容器状态
echo "📊 容器状态:"
docker-compose ps
