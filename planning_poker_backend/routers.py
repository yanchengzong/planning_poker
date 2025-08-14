from fastapi import APIRouter, Depends, HTTPException, WebSocket, WebSocketDisconnect, Query
from sqlalchemy.orm import Session
from typing import List
import crud
import schemas
from database import get_db
from websocket_manager import manager
from models import RoomStatus
import json

# 创建路由器
router = APIRouter()

# 用户相关端点
@router.post("/users/", response_model=schemas.UserResponse)
def create_user(user: schemas.UserCreate, db: Session = Depends(get_db)):
    """创建用户"""
    db_user = crud.get_user_by_username(db, username=user.username)
    if db_user:
        raise HTTPException(status_code=400, detail="用户名已存在")
    return crud.create_user(db=db, user=user)

@router.get("/users/{username}", response_model=schemas.UserResponse)
def get_user(username: str, db: Session = Depends(get_db)):
    """获取用户信息"""
    db_user = crud.get_user_by_username(db, username=username)
    if db_user is None:
        raise HTTPException(status_code=404, detail="用户不存在")
    return db_user

# 房间相关端点
@router.post("/rooms/", response_model=schemas.RoomResponse)
def create_room(room: schemas.RoomCreate, db: Session = Depends(get_db)):
    """创建房间"""
    # 获取或创建用户
    user = crud.get_or_create_user(db, room.creator_username)
    return crud.create_room(db=db, room=room, creator_id=user.id)

@router.get("/rooms/{room_code}", response_model=schemas.RoomDetailResponse)
def get_room(room_code: str, db: Session = Depends(get_db)):
    """获取房间详情"""
    db_room = crud.get_room_by_code(db, room_code=room_code)
    if db_room is None:
        raise HTTPException(status_code=404, detail="房间不存在")
    return db_room

@router.post("/rooms/{room_code}/join")
def join_room(room_code: str, join_request: schemas.JoinRoomRequest, db: Session = Depends(get_db)):
    """加入房间"""
    # 验证房间代码
    if join_request.room_code != room_code:
        raise HTTPException(status_code=400, detail="房间代码不匹配")
    
    # 获取房间
    room = crud.get_room_by_code(db, room_code)
    if not room:
        raise HTTPException(status_code=404, detail="房间不存在")
    
    # 获取或创建用户
    user = crud.get_or_create_user(db, join_request.username)
    
    # 添加到房间
    participant = crud.add_participant_to_room(db, room.id, user.id)
    
    return {
        "message": "成功加入房间",
        "room_code": room_code,
        "username": join_request.username,
        "room_name": room.name
    }

@router.put("/rooms/{room_code}", response_model=schemas.RoomResponse)
def update_room(room_code: str, room_update: schemas.RoomUpdate, db: Session = Depends(get_db)):
    """更新房间状态"""
    room = crud.get_room_by_code(db, room_code)
    if not room:
        raise HTTPException(status_code=404, detail="房间不存在")
    
    updated_room = crud.update_room(db, room.id, room_update)
    return updated_room

# 投票相关端点
@router.post("/rooms/{room_code}/vote")
async def cast_vote(
    room_code: str, 
    vote: schemas.VoteCreate, 
    username: str,
    db: Session = Depends(get_db)
):
    """投票"""
    # 获取房间
    room = crud.get_room_by_code(db, room_code)
    if not room:
        raise HTTPException(status_code=404, detail="房间不存在")
    
    # 获取用户
    user = crud.get_user_by_username(db, username)
    if not user:
        raise HTTPException(status_code=404, detail="用户不存在")
    
    # 设置当前票号（如果房间有的话）
    print(f"🎫 BEFORE - room.current_ticket: '{room.current_ticket}', vote.ticket_number: '{getattr(vote, 'ticket_number', 'NONE')}'")
    vote.ticket_number = room.current_ticket
    print(f"🎫 AFTER - vote.ticket_number: '{vote.ticket_number}'")
    
    # 使用房间的当前故事，确保数据一致性
    if room.current_story:
        vote.story_description = room.current_story
    
    # 创建投票
    db_vote = crud.create_vote(db, room.id, user.id, vote)
    print(f"🗳️ Created vote - room_id: {room.id}, user: {username}, story: '{vote.story_description}', value: {vote.vote_value}, ticket: '{vote.ticket_number}'")
    
    # 通过WebSocket广播投票更新
    await manager.broadcast_vote_update(
        room_code, 
        username, 
        vote.vote_value, 
        vote.story_description
    )
    
    return {
        "message": "投票成功",
        "vote_id": db_vote.id,
        "vote_value": vote.vote_value
    }

@router.get("/rooms/{room_code}/votes", response_model=schemas.VoteSummary)
def get_room_votes(room_code: str, story: str = None, db: Session = Depends(get_db)):
    """获取房间投票结果"""
    room = crud.get_room_by_code(db, room_code)
    if not room:
        raise HTTPException(status_code=404, detail="房间不存在")
    
    # 如果没有指定故事，使用当前故事
    if not story:
        story = room.current_story
    
    if not story:
        raise HTTPException(status_code=400, detail="没有正在进行的用户故事")
    
    votes = crud.get_votes_for_story(db, room.id, story)
    
    return schemas.VoteSummary(
        room_id=room.id,
        story_description=story,
        votes=votes,
        total_votes=len(votes),
        revealed=room.status == RoomStatus.REVEALED
    )

@router.post("/rooms/{room_code}/reveal")
async def reveal_votes(room_code: str, db: Session = Depends(get_db)):
    """显示投票结果"""
    room = crud.get_room_by_code(db, room_code)
    if not room:
        raise HTTPException(status_code=404, detail="房间不存在")
    
    # 更新房间状态为已显示
    room_update = schemas.RoomUpdate(status=RoomStatus.REVEALED)
    crud.update_room(db, room.id, room_update)
    
    # 获取投票结果
    print(f"🔍 REVEAL VOTES - room_code: {room_code}, room_id: {room.id}")
    print(f"🔍 Room current_story: '{room.current_story}'")
    print(f"🔍 Room current_ticket: '{room.current_ticket}'")
    
    votes = crud.get_latest_votes_for_room(db, room.id)
    print(f"🔍 Found {len(votes)} votes from get_latest_votes_for_room")
    
    # 额外调试：直接查询所有该房间的投票
    all_votes = crud.get_all_votes_for_room(db, room.id)
    print(f"🔍 Total votes in room: {len(all_votes)}")
    for vote in all_votes:
        print(f"🔍   Vote: user={vote.user.username}, story='{vote.story_description}', ticket='{vote.ticket_number}', value={vote.vote_value}")
    
    votes_data = [
        {
            "username": vote.user.username,
            "vote_value": vote.vote_value,
            "voted_at": vote.voted_at.isoformat()
        }
        for vote in votes
    ]
    print(f"🔍 Prepared votes_data: {votes_data}")
    
    # 通过WebSocket广播结果
    await manager.broadcast_reveal_votes(room_code, votes_data)
    
    return {
        "message": "投票结果已显示",
        "votes": votes_data
    }

@router.post("/rooms/{room_code}/new-story")
async def new_story(
    room_code: str, 
    story_request: dict,
    db: Session = Depends(get_db)
):
    """开始新的用户故事"""
    print(f"🚀 NEW STORY API CALLED - room_code: {room_code}, request: {story_request}")
    room = crud.get_room_by_code(db, room_code)
    if not room:
        raise HTTPException(status_code=404, detail="房间不存在")
    
    story = story_request.get("story", "")
    ticket = story_request.get("ticket", "")
    
    if not story:
        raise HTTPException(status_code=400, detail="用户故事不能为空")
    
    # 保留历史投票记录，不删除旧投票
    # 每轮投票都有不同的故事和票号，应该保存为历史记录
    print(f"🏛️ Preserving history - previous story: '{room.current_story}', new story: '{story}'")
    
    # 更新房间状态
    room_update = schemas.RoomUpdate(
        status=RoomStatus.VOTING,
        current_story=story,
        current_ticket=ticket if ticket else None
    )
    print(f"Debug: Starting new story - room_id: {room.id}, story: '{story}', ticket: '{ticket}'")
    updated_room = crud.update_room(db, room.id, room_update)
    print(f"Debug: Room updated successfully - current_story: '{updated_room.current_story}'")
    
    # 通过WebSocket广播新故事
    await manager.broadcast_new_story(room_code, story, ticket)
    
    return {
        "message": "新用户故事已开始",
        "story": story,
        "ticket": ticket
    }

@router.get("/rooms/{room_code}/tickets/history")
def get_ticket_history(room_code: str, db: Session = Depends(get_db)):
    """获取房间所有票号的投票历史"""
    room = crud.get_room_by_code(db, room_code)
    if not room:
        raise HTTPException(status_code=404, detail="房间不存在")
    
    # 获取所有票号的投票历史
    ticket_history = crud.get_ticket_voting_history(db, room.id)
    
    return {
        "room_code": room_code,
        "ticket_history": ticket_history
    }

@router.get("/rooms/{room_code}/tickets/{ticket_number}/votes")
def get_ticket_votes(room_code: str, ticket_number: str, db: Session = Depends(get_db)):
    """获取特定票号的所有投票"""
    room = crud.get_room_by_code(db, room_code)
    if not room:
        raise HTTPException(status_code=404, detail="房间不存在")
    
    # 获取特定票号的投票
    votes = crud.get_votes_by_ticket(db, room.id, ticket_number)
    
    votes_data = [
        {
            "username": vote.user.username,
            "vote_value": vote.vote_value,
            "story_description": vote.story_description,
            "voted_at": vote.voted_at.isoformat()
        }
        for vote in votes
    ]
    
    return {
        "room_code": room_code,
        "ticket_number": ticket_number,
        "votes": votes_data,
        "total_votes": len(votes_data)
    }

@router.post("/rooms/{room_code}/reset")
async def reset_voting(room_code: str, db: Session = Depends(get_db)):
    """重置投票"""
    room = crud.get_room_by_code(db, room_code)
    if not room:
        raise HTTPException(status_code=404, detail="房间不存在")
    
    # 清除当前故事的投票
    if room.current_story:
        crud.clear_votes_for_story(db, room.id, room.current_story)
    
    # 更新房间状态
    room_update = schemas.RoomUpdate(status=RoomStatus.VOTING)
    crud.update_room(db, room.id, room_update)
    
    # 通过WebSocket广播重置
    await manager.broadcast_reset_votes(room_code)
    
    return {"message": "投票已重置"}

# WebSocket端点
@router.websocket("/ws/{room_code}")
async def websocket_endpoint(
    websocket: WebSocket, 
    room_code: str, 
    username: str = Query(...)
):
    """WebSocket连接端点"""
    await manager.connect(websocket, room_code, username)
    try:
        while True:
            # 保持连接活跃
            data = await websocket.receive_text()
            
            # 可以处理客户端发送的消息
            try:
                message_data = json.loads(data)
                message_type = message_data.get("type")
                
                if message_type == "ping":
                    # 响应心跳
                    await websocket.send_text(json.dumps({"type": "pong"}))
                
            except json.JSONDecodeError:
                pass
                
    except WebSocketDisconnect:
        await manager.disconnect(websocket)

# 获取房间在线用户
@router.get("/rooms/{room_code}/online-users")
def get_online_users(room_code: str):
    """获取房间在线用户"""
    users = manager.get_room_users(room_code)
    return {
        "room_code": room_code,
        "online_users": users,
        "count": len(users)
    }
