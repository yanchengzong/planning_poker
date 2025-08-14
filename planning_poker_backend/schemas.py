from pydantic import BaseModel, EmailStr
from typing import List, Optional
from datetime import datetime
from models import RoomStatus

# 用户相关模式
class UserBase(BaseModel):
    username: str
    email: Optional[EmailStr] = None

class UserCreate(UserBase):
    password: Optional[str] = None

class UserResponse(UserBase):
    id: int
    is_active: bool
    created_at: datetime
    
    class Config:
        from_attributes = True

# 房间相关模式  
class RoomBase(BaseModel):
    name: str
    description: Optional[str] = None

class RoomCreate(RoomBase):
    creator_username: str

class RoomResponse(RoomBase):
    id: int
    room_code: str
    creator_id: int
    status: RoomStatus
    current_story: Optional[str] = None
    current_ticket: Optional[str] = None
    is_active: bool
    created_at: datetime
    updated_at: datetime
    
    class Config:
        from_attributes = True

class RoomUpdate(BaseModel):
    status: Optional[RoomStatus] = None
    current_story: Optional[str] = None
    current_ticket: Optional[str] = None

# 投票相关模式
class VoteCreate(BaseModel):
    vote_value: str
    story_description: str
    ticket_number: Optional[str] = None

class VoteResponse(BaseModel):
    id: int
    room_id: int
    user_id: int
    story_description: str
    ticket_number: Optional[str] = None
    vote_value: str
    voted_at: datetime
    user: UserResponse
    
    class Config:
        from_attributes = True

# 房间参与者模式
class RoomParticipantResponse(BaseModel):
    id: int
    room_id: int
    user_id: int
    joined_at: datetime
    is_active: bool
    user: UserResponse
    
    class Config:
        from_attributes = True

# 房间详情（包含参与者和投票）
class RoomDetailResponse(RoomResponse):
    creator: UserResponse
    participants: List[RoomParticipantResponse]
    votes: List[VoteResponse]

# 加入房间模式
class JoinRoomRequest(BaseModel):
    room_code: str
    username: str

# WebSocket 消息模式
class WSMessage(BaseModel):
    type: str  # "vote", "reveal", "new_story", "user_joined", "user_left"
    data: dict
    room_code: str
    username: Optional[str] = None

# 投票结果汇总
class VoteSummary(BaseModel):
    room_id: int
    story_description: str
    votes: List[VoteResponse]
    total_votes: int
    revealed: bool
