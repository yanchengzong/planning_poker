from fastapi import WebSocket
from typing import Dict, List
import json
import asyncio
from schemas import WSMessage

class ConnectionManager:
    def __init__(self):
        # 存储每个房间的连接：{room_code: {user_id: websocket}}
        self.room_connections: Dict[str, Dict[str, WebSocket]] = {}
        # 存储用户信息：{websocket_id: {"room_code": str, "username": str}}
        self.connection_info: Dict[str, Dict[str, str]] = {}

    async def connect(self, websocket: WebSocket, room_code: str, username: str):
        """用户连接到房间"""
        await websocket.accept()
        
        # 初始化房间连接字典
        if room_code not in self.room_connections:
            self.room_connections[room_code] = {}
        
        # 存储连接
        connection_id = f"{id(websocket)}"
        self.room_connections[room_code][username] = websocket
        self.connection_info[connection_id] = {
            "room_code": room_code,
            "username": username
        }
        
        # 通知房间内其他用户有新用户加入
        await self.broadcast_to_room(
            room_code,
            WSMessage(
                type="user_joined",
                data={"username": username},
                room_code=room_code,
                username=username
            ),
            exclude_user=username
        )
        
        print(f"用户 {username} 加入房间 {room_code}")

    async def disconnect(self, websocket: WebSocket):
        """用户断开连接"""
        connection_id = f"{id(websocket)}"
        
        if connection_id in self.connection_info:
            info = self.connection_info[connection_id]
            room_code = info["room_code"]
            username = info["username"]
            
            # 从房间连接中移除
            if room_code in self.room_connections:
                if username in self.room_connections[room_code]:
                    del self.room_connections[room_code][username]
                
                # 如果房间没有连接了，清理房间
                if not self.room_connections[room_code]:
                    del self.room_connections[room_code]
                else:
                    # 通知房间内其他用户有用户离开
                    await self.broadcast_to_room(
                        room_code,
                        WSMessage(
                            type="user_left",
                            data={"username": username},
                            room_code=room_code,
                            username=username
                        )
                    )
            
            # 清理连接信息
            del self.connection_info[connection_id]
            
            print(f"用户 {username} 离开房间 {room_code}")

    async def send_personal_message(self, message: WSMessage, websocket: WebSocket):
        """发送个人消息"""
        try:
            await websocket.send_text(message.model_dump_json())
        except Exception as e:
            print(f"发送个人消息失败: {e}")

    async def broadcast_to_room(self, room_code: str, message: WSMessage, exclude_user: str = None):
        """向房间内所有用户广播消息"""
        if room_code not in self.room_connections:
            return
        
        disconnected_users = []
        
        for username, websocket in self.room_connections[room_code].items():
            if exclude_user and username == exclude_user:
                continue
            
            try:
                await websocket.send_text(message.model_dump_json())
            except Exception as e:
                print(f"向用户 {username} 发送消息失败: {e}")
                disconnected_users.append(username)
        
        # 清理断开的连接
        for username in disconnected_users:
            if username in self.room_connections[room_code]:
                del self.room_connections[room_code][username]

    async def broadcast_vote_update(self, room_code: str, username: str, vote_value: str, story: str):
        """广播投票更新"""
        message = WSMessage(
            type="vote_cast",
            data={
                "username": username,
                "vote_value": vote_value,
                "story": story,
                "has_voted": True
            },
            room_code=room_code,
            username=username
        )
        await self.broadcast_to_room(room_code, message)

    async def broadcast_reveal_votes(self, room_code: str, votes_data: List[Dict]):
        """广播显示投票结果"""
        message = WSMessage(
            type="votes_revealed",
            data={
                "votes": votes_data,
                "revealed": True
            },
            room_code=room_code
        )
        await self.broadcast_to_room(room_code, message)

    async def broadcast_new_story(self, room_code: str, story: str, ticket: str = ""):
        """广播新用户故事"""
        message = WSMessage(
            type="new_story",
            data={
                "story": story,
                "ticket": ticket,
                "revealed": False
            },
            room_code=room_code
        )
        await self.broadcast_to_room(room_code, message)

    async def broadcast_reset_votes(self, room_code: str):
        """广播重置投票"""
        message = WSMessage(
            type="votes_reset",
            data={"revealed": False},
            room_code=room_code
        )
        await self.broadcast_to_room(room_code, message)

    def get_room_users(self, room_code: str) -> List[str]:
        """获取房间内的用户列表"""
        if room_code in self.room_connections:
            return list(self.room_connections[room_code].keys())
        return []

# 全局连接管理器实例
manager = ConnectionManager()
