#!/usr/bin/env python3
"""
数据库初始化脚本
创建 planning_poker 数据库和表结构
"""

import pymysql
from config import settings
from database import create_tables
import sys

def create_database():
    """创建数据库"""
    try:
        # 连接MySQL（不指定数据库）
        connection = pymysql.connect(
            host=settings.db_host,
            port=settings.db_port,
            user=settings.db_user,
            password=settings.db_password,
            charset='utf8mb4'
        )
        
        with connection.cursor() as cursor:
            # 创建数据库
            cursor.execute(f"CREATE DATABASE IF NOT EXISTS {settings.db_name} CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci")
            print(f"✅ 数据库 '{settings.db_name}' 创建成功")
            
        connection.close()
        return True
        
    except Exception as e:
        print(f"❌ 创建数据库失败: {e}")
        return False

def init_database():
    """初始化数据库"""
    print("🚀 开始初始化 Planning Poker 数据库...")
    
    # 1. 创建数据库
    if not create_database():
        sys.exit(1)
    
    # 2. 创建表结构
    try:
        create_tables()
        print("✅ 数据库表结构创建成功")
    except Exception as e:
        print(f"❌ 创建表结构失败: {e}")
        sys.exit(1)
    
    print("🎉 数据库初始化完成！")
    print(f"""
数据库信息：
📍 主机: {settings.db_host}:{settings.db_port}
🗄️ 数据库: {settings.db_name}
👤 用户: {settings.db_user}
    """)

if __name__ == "__main__":
    init_database()
