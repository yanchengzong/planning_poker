@echo off
chcp 65001 >nul
echo 🚀 Planning Poker 快速部署脚本
echo =================================

REM 检查Docker
docker --version >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Docker 未安装，请先安装 Docker Desktop
    pause
    exit /b 1
)

REM 检查Docker Compose
docker-compose --version >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Docker Compose 未安装，请先安装 Docker Compose
    pause
    exit /b 1
)

REM 检查Flutter
flutter --version >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Flutter 未安装，请先安装 Flutter SDK
    pause
    exit /b 1
)

echo ✅ 环境检查通过

REM 创建环境变量文件
if not exist "planning_poker_backend\.env" (
    echo 📝 创建环境配置文件...
    copy "planning_poker_backend\env_template.txt" "planning_poker_backend\.env"
    echo ⚠️  请编辑 planning_poker_backend\.env 文件，修改数据库密码等配置
    pause
)

REM 构建Flutter Web应用
echo 🔨 构建 Flutter Web 应用...
cd scrum_poker_app
flutter build web --release
cd ..

echo ✅ Flutter 应用构建完成

REM 停止现有容器
echo 🛑 停止现有容器...
docker-compose down

REM 构建并启动服务
echo 🏗️  构建并启动服务...
docker-compose up --build -d

REM 等待服务启动
echo ⏳ 等待服务启动...
timeout /t 15 /nobreak >nul

REM 健康检查
echo 🔍 检查服务状态...

REM 检查后端API
curl -f http://localhost:8000/health >nul 2>&1
if %errorlevel% equ 0 (
    echo ✅ FastAPI 后端运行正常
) else (
    echo ❌ FastAPI 后端连接失败
)

REM 检查Nginx
curl -f http://localhost/health >nul 2>&1
if %errorlevel% equ 0 (
    echo ✅ Nginx 前端运行正常
) else (
    echo ❌ Nginx 前端连接失败
)

echo.
echo 🎉 部署完成！
echo =================================
echo 📱 前端地址: http://localhost
echo 📊 API文档: http://localhost/api/docs
echo 🔧 健康检查: http://localhost/health
echo.
echo 📋 管理命令:
echo   查看日志: docker-compose logs -f
echo   停止服务: docker-compose down
echo   重启服务: docker-compose restart
echo.

REM 显示容器状态
echo 📊 容器状态:
docker-compose ps

echo.
echo 按任意键退出...
pause >nul
