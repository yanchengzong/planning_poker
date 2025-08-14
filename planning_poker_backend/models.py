from sqlalchemy import Column, Integer, String, DateTime, ForeignKey, Boolean, Text, Enum
from sqlalchemy.orm import relationship
from sqlalchemy.sql import func
from database import Base
import enum

class RoomStatus(enum.Enum):
    WAITING = "waiting"
    VOTING = "voting"
    REVEALED = "revealed"
    COMPLETED = "completed"

class User(Base):
    __tablename__ = "users"
    
    id = Column(Integer, primary_key=True, index=True)
    username = Column(String(50), unique=True, index=True, nullable=False)
    email = Column(String(100), unique=True, index=True, nullable=True)
    hashed_password = Column(String(255), nullable=True)  # 简单模式下可为空
    is_active = Column(Boolean, default=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    
    # 关系
    rooms_created = relationship("Room", back_populates="creator")
    votes = relationship("Vote", back_populates="user")
    room_participants = relationship("RoomParticipant", back_populates="user")

class Room(Base):
    __tablename__ = "rooms"
    
    id = Column(Integer, primary_key=True, index=True)
    name = Column(String(100), nullable=False)
    description = Column(Text, nullable=True)
    room_code = Column(String(10), unique=True, index=True, nullable=False)
    creator_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    status = Column(Enum(RoomStatus), default=RoomStatus.WAITING)
    current_story = Column(Text, nullable=True)
    current_ticket = Column(String(100), nullable=True)  # 当前ticket号
    is_active = Column(Boolean, default=True)
    created_at = Column(DateTime(timezone=True), server_default=func.now())
    updated_at = Column(DateTime(timezone=True), server_default=func.now(), onupdate=func.now())
    
    # 关系
    creator = relationship("User", back_populates="rooms_created")
    participants = relationship("RoomParticipant", back_populates="room")
    votes = relationship("Vote", back_populates="room")

class RoomParticipant(Base):
    __tablename__ = "room_participants"
    
    id = Column(Integer, primary_key=True, index=True)
    room_id = Column(Integer, ForeignKey("rooms.id"), nullable=False)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    joined_at = Column(DateTime(timezone=True), server_default=func.now())
    is_active = Column(Boolean, default=True)
    
    # 关系
    room = relationship("Room", back_populates="participants")
    user = relationship("User", back_populates="room_participants")

class Vote(Base):
    __tablename__ = "votes"
    
    id = Column(Integer, primary_key=True, index=True)
    room_id = Column(Integer, ForeignKey("rooms.id"), nullable=False)
    user_id = Column(Integer, ForeignKey("users.id"), nullable=False)
    story_description = Column(Text, nullable=False)
    ticket_number = Column(String(100), nullable=True)  # ticket号
    vote_value = Column(String(10), nullable=False)  # 支持 "0", "1", "2", "3", "5", "8", "13", "21", "34", "55", "89", "?", "☕"
    voted_at = Column(DateTime(timezone=True), server_default=func.now())
    
    # 关系
    room = relationship("Room", back_populates="votes")
    user = relationship("User", back_populates="votes")
