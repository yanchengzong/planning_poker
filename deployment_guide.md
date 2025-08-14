# Planning Poker 服务器部署指南

## 🚀 部署架构

```
用户 → Nginx (80端口) → Flutter Web (静态文件)
                     → FastAPI (8000端口) /api 路径
```

## 📋 部署准备

### 系统要求
- Ubuntu 20.04+ 或 CentOS 8+
- Python 3.8+
- Node.js 16+ (用于Flutter Web构建)
- MySQL 8.0+
- Nginx

## 🔧 1. 服务器环境搭建

### 安装基础软件
```bash
# Ubuntu
sudo apt update
sudo apt install -y python3 python3-pip python3-venv nginx mysql-server

# CentOS
sudo yum update
sudo yum install -y python3 python3-pip nginx mysql-server
```

### 安装Flutter
```bash
# 下载Flutter SDK
cd /opt
sudo wget https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.16.0-stable.tar.xz
sudo tar xf flutter_linux_3.16.0-stable.tar.xz
sudo chmod -R 755 /opt/flutter

# 添加到PATH
echo 'export PATH="$PATH:/opt/flutter/bin"' >> ~/.bashrc
source ~/.bashrc

# 验证安装
flutter doctor
```

## 🗄️ 2. 数据库配置

### MySQL设置
```bash
# 安全配置
sudo mysql_secure_installation

# 登录MySQL
sudo mysql -u root -p

# 创建数据库和用户
CREATE DATABASE planning_poker;
CREATE USER 'planning_poker'@'localhost' IDENTIFIED BY 'your_secure_password';
GRANT ALL PRIVILEGES ON planning_poker.* TO 'planning_poker'@'localhost';
FLUSH PRIVILEGES;
EXIT;
```

## 🖥️ 3. 后端部署

### 创建部署目录
```bash
sudo mkdir -p /var/www/planning-poker
sudo chown $USER:$USER /var/www/planning-poker
cd /var/www/planning-poker
```

### 上传后端代码
```bash
# 创建目录结构
mkdir backend
cd backend

# 上传planning_poker_backend目录下的所有文件
# 可以使用scp, rsync, 或git clone
```

### 创建生产环境配置
```bash
# 创建生产配置文件
cat > /var/www/planning-poker/backend/config_prod.py << 'EOF'
from pydantic_settings import BaseSettings

class Settings(BaseSettings):
    # 数据库配置
    db_host: str = "localhost"
    db_port: int = 3306
    db_user: str = "planning_poker"
    db_password: str = "your_secure_password"
    db_name: str = "planning_poker"
    
    # 服务器配置
    host: str = "0.0.0.0"
    port: int = 8000
    
    # 安全配置
    secret_key: str = "your-super-secret-key-change-this-in-production"
    
    class Config:
        env_file = ".env"

settings = Settings()
EOF
```

### 安装Python依赖
```bash
cd /var/www/planning-poker/backend

# 创建虚拟环境
python3 -m venv venv
source venv/bin/activate

# 安装依赖
pip install -r requirements.txt
```

### 初始化数据库
```bash
# 修改config.py使用生产配置
cp config.py config_dev.py
cp config_prod.py config.py

# 初始化数据库表
python init_db.py
```

### 创建systemd服务
```bash
sudo cat > /etc/systemd/system/planning-poker-api.service << 'EOF'
[Unit]
Description=Planning Poker FastAPI
After=network.target

[Service]
User=www-data
Group=www-data
WorkingDirectory=/var/www/planning-poker/backend
Environment=PATH=/var/www/planning-poker/backend/venv/bin
ExecStart=/var/www/planning-poker/backend/venv/bin/python -m uvicorn main:app --host 0.0.0.0 --port 8000
Restart=always

[Install]
WantedBy=multi-user.target
EOF

# 启动服务
sudo systemctl daemon-reload
sudo systemctl enable planning-poker-api
sudo systemctl start planning-poker-api

# 检查状态
sudo systemctl status planning-poker-api
```

## 🎨 4. 前端部署

### 修改API配置
```bash
cd /var/www/planning-poker

# 上传前端代码
# 上传scrum_poker_app目录下的所有文件

# 修改API地址为生产环境
cd scrum_poker_app/lib
```

创建生产环境的API配置：
```dart
// 修改 api_service.dart 中的 baseUrl
class ApiService {
  // 生产环境使用相对路径，通过Nginx代理
  static const String baseUrl = '/api/v1';
  // 或者使用完整域名
  // static const String baseUrl = 'https://your-domain.com/api/v1';
```

### 构建Flutter Web
```bash
cd /var/www/planning-poker/scrum_poker_app

# 构建生产版本
flutter build web --release

# 复制构建文件到Web目录
sudo mkdir -p /var/www/html/planning-poker
sudo cp -r build/web/* /var/www/html/planning-poker/
sudo chown -R www-data:www-data /var/www/html/planning-poker
```

## 🌐 5. Nginx配置

### 创建Nginx配置
```bash
sudo cat > /etc/nginx/sites-available/planning-poker << 'EOF'
server {
    listen 80;
    server_name your-domain.com;  # 替换为你的域名或IP
    
    root /var/www/html/planning-poker;
    index index.html;
    
    # 前端静态文件
    location / {
        try_files $uri $uri/ /index.html;
        
        # 添加缓存头
        location ~* \.(js|css|png|jpg|jpeg|gif|ico|svg)$ {
            expires 1y;
            add_header Cache-Control "public, immutable";
        }
    }
    
    # API代理到后端
    location /api/ {
        proxy_pass http://localhost:8000/;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        
        # WebSocket支持
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
    }
    
    # WebSocket专用路径 (如果需要)
    location /ws {
        proxy_pass http://localhost:8000/ws;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }
}
EOF

# 启用站点
sudo ln -s /etc/nginx/sites-available/planning-poker /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl reload nginx
```

## 🔒 6. SSL配置 (可选但推荐)

### 使用Let's Encrypt
```bash
# 安装Certbot
sudo apt install certbot python3-certbot-nginx

# 获取SSL证书
sudo certbot --nginx -d your-domain.com

# 自动续期
sudo crontab -e
# 添加以下行：
# 0 12 * * * /usr/bin/certbot renew --quiet
```

## 🚀 7. 部署脚本

创建自动化部署脚本：

```bash
cat > /var/www/planning-poker/deploy.sh << 'EOF'
#!/bin/bash

echo "🚀 Planning Poker 部署脚本"

# 1. 停止服务
sudo systemctl stop planning-poker-api

# 2. 备份当前版本
cp -r backend backend_backup_$(date +%Y%m%d_%H%M%S)

# 3. 更新后端代码
cd backend
source venv/bin/activate
pip install -r requirements.txt

# 4. 数据库迁移 (如果需要)
# python init_db.py

# 5. 构建前端
cd ../scrum_poker_app
flutter build web --release
sudo cp -r build/web/* /var/www/html/planning-poker/

# 6. 重启服务
sudo systemctl start planning-poker-api
sudo systemctl reload nginx

echo "✅ 部署完成！"
echo "🌐 访问地址: http://your-domain.com"
EOF

chmod +x /var/www/planning-poker/deploy.sh
```

## 📱 8. 域名和DNS配置

### 域名解析
```
A记录: your-domain.com → 服务器IP地址
CNAME: www.your-domain.com → your-domain.com
```

## 📊 9. 监控和日志

### 查看日志
```bash
# 后端API日志
sudo journalctl -u planning-poker-api -f

# Nginx日志
sudo tail -f /var/log/nginx/access.log
sudo tail -f /var/log/nginx/error.log

# 系统资源监控
htop
```

### 性能监控
```bash
# 安装监控工具
sudo apt install htop iotop nethogs

# 数据库监控
sudo mysql -u root -p -e "SHOW PROCESSLIST;"
```

## 🛠️ 10. 故障排除

### 常见问题

1. **后端无法启动**
```bash
sudo systemctl status planning-poker-api
sudo journalctl -u planning-poker-api --no-pager
```

2. **数据库连接失败**
```bash
# 检查MySQL状态
sudo systemctl status mysql
# 测试连接
mysql -u planning_poker -p planning_poker
```

3. **Nginx配置错误**
```bash
sudo nginx -t
sudo systemctl status nginx
```

4. **权限问题**
```bash
sudo chown -R www-data:www-data /var/www/html/planning-poker
sudo chmod -R 755 /var/www/html/planning-poker
```

## 🔄 11. 更新和维护

### 定期更新
```bash
# 系统更新
sudo apt update && sudo apt upgrade

# 应用更新
cd /var/www/planning-poker
./deploy.sh
```

### 备份策略
```bash
# 数据库备份
mysqldump -u planning_poker -p planning_poker > backup_$(date +%Y%m%d).sql

# 应用备份
tar -czf planning_poker_backup_$(date +%Y%m%d).tar.gz /var/www/planning-poker
```

## 📞 支持

部署完成后，Planning Poker将在以下地址可用：
- **Web界面**: http://your-domain.com (端口80)
- **API文档**: http://your-domain.com/api/docs
- **健康检查**: http://your-domain.com/api/health

祝你部署成功！🎉
EOF
