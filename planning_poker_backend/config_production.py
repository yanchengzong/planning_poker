from pydantic_settings import BaseSettings
import os

class Settings(BaseSettings):
    # 数据库配置
    db_host: str = os.getenv("DB_HOST", "localhost")
    db_port: int = int(os.getenv("DB_PORT", "3306"))
    db_user: str = os.getenv("DB_USER", "planning_poker")
    db_password: str = os.getenv("DB_PASSWORD", "your_secure_password")
    db_name: str = os.getenv("DB_NAME", "planning_poker")
    
    @property
    def database_url(self) -> str:
        return f"mysql+pymysql://{self.db_user}:{self.db_password}@{self.db_host}:{self.db_port}/{self.db_name}"
    
    # 服务器配置
    host: str = os.getenv("HOST", "0.0.0.0")
    port: int = int(os.getenv("PORT", "8000"))
    
    # 安全配置
    secret_key: str = os.getenv("SECRET_KEY", "your-super-secret-key-change-this-in-production")
    
    # CORS配置
    cors_origins: list = [
        "http://localhost",
        "http://localhost:80",
        "http://your-domain.com",
        "https://your-domain.com",
    ]
    
    # 日志级别
    log_level: str = os.getenv("LOG_LEVEL", "INFO")
    
    class Config:
        env_file = ".env"

settings = Settings()
