from pydantic_settings import BaseSettings
from typing import Optional

class Settings(BaseSettings):
    # 数据库配置
    database_url: str = "mysql+pymysql://elvis:isvia@localhost:3306/planning_poker"
    db_host: str = "localhost"
    db_port: int = 3306
    db_user: str = "elvis"
    db_password: str = "isvia"
    db_name: str = "planning_poker"
    
    # 应用配置
    secret_key: str = "your-super-secret-key-change-this-in-production"
    algorithm: str = "HS256"
    access_token_expire_minutes: int = 30
    
    # 服务器配置
    host: str = "0.0.0.0"
    port: int = 8000
    
    class Config:
        env_file = ".env"

settings = Settings()
