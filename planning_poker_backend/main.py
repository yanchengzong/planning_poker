from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import HTMLResponse
import uvicorn
from contextlib import asynccontextmanager

import routers
from database import create_tables, engine
from config import settings
import models

# 应用启动时创建数据库表
@asynccontextmanager
async def lifespan(app: FastAPI):
    # 启动时执行
    print("🚀 启动 Planning Poker API 服务器...")
    
    # 创建数据库表
    try:
        create_tables()
        print("✅ 数据库表创建成功")
    except Exception as e:
        print(f"❌ 数据库表创建失败: {e}")
    
    yield
    
    # 关闭时执行
    print("🛑 关闭 Planning Poker API 服务器...")

# 创建FastAPI应用
app = FastAPI(
    title="Planning Poker API",
    description="敏捷开发团队的 Planning Poker 估值工具 API",
    version="1.0.0",
    docs_url="/docs",
    redoc_url="/redoc",
    lifespan=lifespan
)

# 配置CORS，允许Flutter应用访问
app.add_middleware(
    CORSMiddleware,
    allow_origins=[
        "http://localhost:3000",  # Flutter Web开发服务器
        "http://127.0.0.1:3000",
        "http://localhost:8080",
        "http://127.0.0.1:8080",
        "http://localhost",
        "http://127.0.0.1",
        "*"  # 开发环境允许所有来源，生产环境应该限制
    ],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# 包含路由
app.include_router(routers.router, prefix="/api/v1")

# 根端点
@app.get("/", response_class=HTMLResponse)
async def root():
    """API首页"""
    return """
    <!DOCTYPE html>
    <html>
    <head>
        <title>Planning Poker API</title>
        <style>
            body { font-family: Arial, sans-serif; max-width: 800px; margin: 50px auto; padding: 20px; }
            .header { text-align: center; color: #2196F3; }
            .section { margin: 20px 0; padding: 15px; border-left: 3px solid #2196F3; background: #f5f5f5; }
            .endpoint { background: #e3f2fd; padding: 10px; margin: 5px 0; border-radius: 4px; }
            .method { font-weight: bold; color: #1976D2; }
            code { background: #f0f0f0; padding: 2px 4px; border-radius: 2px; }
        </style>
    </head>
    <body>
        <div class="header">
            <h1>🎯 Planning Poker API</h1>
            <p>敏捷开发团队的估值工具后端服务</p>
        </div>
        
        <div class="section">
            <h2>📊 服务状态</h2>
            <p>✅ API 服务正在运行</p>
            <p>🔗 数据库连接正常</p>
            <p>🌐 WebSocket 支持已启用</p>
        </div>
        
        <div class="section">
            <h2>📝 主要功能</h2>
            <ul>
                <li>🏠 房间管理（创建、加入、管理）</li>
                <li>👥 多用户支持</li>
                <li>🗳️ 实时投票功能</li>
                <li>📊 投票结果统计</li>
                <li>⚡ WebSocket 实时通信</li>
                <li>📱 跨平台支持</li>
            </ul>
        </div>
        
        <div class="section">
            <h2>🔗 API 端点</h2>
            
            <div class="endpoint">
                <span class="method">POST</span> <code>/api/v1/rooms/</code> - 创建房间
            </div>
            
            <div class="endpoint">
                <span class="method">GET</span> <code>/api/v1/rooms/{room_code}</code> - 获取房间信息
            </div>
            
            <div class="endpoint">
                <span class="method">POST</span> <code>/api/v1/rooms/{room_code}/join</code> - 加入房间
            </div>
            
            <div class="endpoint">
                <span class="method">POST</span> <code>/api/v1/rooms/{room_code}/vote</code> - 投票
            </div>
            
            <div class="endpoint">
                <span class="method">GET</span> <code>/api/v1/rooms/{room_code}/votes</code> - 获取投票结果
            </div>
            
            <div class="endpoint">
                <span class="method">POST</span> <code>/api/v1/rooms/{room_code}/reveal</code> - 显示投票结果
            </div>
            
            <div class="endpoint">
                <span class="method">WebSocket</span> <code>/api/v1/ws/{room_code}?username={username}</code> - 实时通信
            </div>
        </div>
        
        <div class="section">
            <h2>📖 文档</h2>
            <p>
                <a href="/docs" target="_blank">📋 Swagger UI 文档</a> | 
                <a href="/redoc" target="_blank">📚 ReDoc 文档</a>
            </p>
        </div>
        
        <div class="section">
            <h2>🔧 技术栈</h2>
            <ul>
                <li>🐍 Python + FastAPI</li>
                <li>🗄️ MySQL 数据库</li>
                <li>🔌 WebSocket 实时通信</li>
                <li>📊 SQLAlchemy ORM</li>
                <li>✅ Pydantic 数据验证</li>
            </ul>
        </div>
        
        <footer style="text-align: center; margin-top: 40px; color: #666;">
            <p>© 2024 Planning Poker API - 为敏捷团队而生</p>
        </footer>
    </body>
    </html>
    """

# 健康检查端点
@app.get("/health")
async def health_check():
    """健康检查"""
    try:
        # 测试数据库连接
        from database import SessionLocal
        db = SessionLocal()
        db.execute("SELECT 1")
        db.close()
        
        return {
            "status": "healthy",
            "message": "API服务正常运行",
            "database": "connected",
            "version": "1.0.0"
        }
    except Exception as e:
        raise HTTPException(status_code=503, detail=f"服务不可用: {str(e)}")

# 运行服务器
if __name__ == "__main__":
    print(f"""
    🎯 Planning Poker API 服务器启动
    
    📍 地址: http://{settings.host}:{settings.port}
    📊 文档: http://{settings.host}:{settings.port}/docs
    🔧 配置: 数据库 {settings.db_host}:{settings.db_port}
    
    """)
    
    uvicorn.run(
        "main:app",
        host=settings.host,
        port=settings.port,
        reload=True,  # 开发模式自动重载
        log_level="info"
    )
