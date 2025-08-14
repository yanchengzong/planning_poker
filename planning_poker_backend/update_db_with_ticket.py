#!/usr/bin/env python3
"""
数据库更新脚本：添加ticket字段支持
为rooms表添加current_ticket字段，为votes表添加ticket_number字段
"""

import pymysql
from config import settings
import sys

def update_database():
    """更新数据库表结构"""
    print("🚀 开始更新 Planning Poker 数据库表结构...")
    
    try:
        # 连接MySQL数据库
        connection = pymysql.connect(
            host=settings.db_host,
            port=settings.db_port,
            user=settings.db_user,
            password=settings.db_password,
            database=settings.db_name,
            charset='utf8mb4'
        )
        
        with connection.cursor() as cursor:
            # 检查rooms表是否已有current_ticket字段
            cursor.execute("""
                SELECT COUNT(*) 
                FROM information_schema.columns 
                WHERE table_schema = %s 
                AND table_name = 'rooms' 
                AND column_name = 'current_ticket'
            """, (settings.db_name,))
            
            rooms_has_ticket = cursor.fetchone()[0] > 0
            
            if not rooms_has_ticket:
                # 为rooms表添加current_ticket字段
                cursor.execute("""
                    ALTER TABLE rooms 
                    ADD COLUMN current_ticket VARCHAR(100) NULL 
                    COMMENT '当前ticket号'
                """)
                print("✅ rooms表添加current_ticket字段成功")
            else:
                print("ℹ️ rooms表已存在current_ticket字段")
            
            # 检查votes表是否已有ticket_number字段
            cursor.execute("""
                SELECT COUNT(*) 
                FROM information_schema.columns 
                WHERE table_schema = %s 
                AND table_name = 'votes' 
                AND column_name = 'ticket_number'
            """, (settings.db_name,))
            
            votes_has_ticket = cursor.fetchone()[0] > 0
            
            if not votes_has_ticket:
                # 为votes表添加ticket_number字段
                cursor.execute("""
                    ALTER TABLE votes 
                    ADD COLUMN ticket_number VARCHAR(100) NULL 
                    COMMENT 'ticket号'
                """)
                print("✅ votes表添加ticket_number字段成功")
            else:
                print("ℹ️ votes表已存在ticket_number字段")
        
        connection.commit()
        connection.close()
        
        print("🎉 数据库表结构更新完成！")
        print(f"""
更新内容：
📍 rooms表: current_ticket字段 (VARCHAR(100))
📍 votes表: ticket_number字段 (VARCHAR(100))
🗄️ 数据库: {settings.db_name}
👤 用户: {settings.db_user}
        """)
        
        return True
        
    except Exception as e:
        print(f"❌ 更新数据库表结构失败: {e}")
        return False

if __name__ == "__main__":
    success = update_database()
    if not success:
        sys.exit(1)
