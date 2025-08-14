from sqlalchemy.orm import Session, joinedload
from sqlalchemy import and_, desc
from models import User, Room, RoomParticipant, Vote, RoomStatus
import schemas
import random
import string
from datetime import datetime

# 生成房间代码
def generate_room_code() -> str:
    return ''.join(random.choices(string.ascii_uppercase + string.digits, k=6))

# 用户CRUD操作
def get_user_by_username(db: Session, username: str):
    return db.query(User).filter(User.username == username).first()

def create_user(db: Session, user: schemas.UserCreate):
    db_user = User(
        username=user.username,
        email=user.email,
        hashed_password=user.password  # 简单实现，实际应该加密
    )
    db.add(db_user)
    db.commit()
    db.refresh(db_user)
    return db_user

def get_or_create_user(db: Session, username: str, email: str = None):
    user = get_user_by_username(db, username)
    if not user:
        user_data = schemas.UserCreate(username=username, email=email)
        user = create_user(db, user_data)
    return user

# 房间CRUD操作
def create_room(db: Session, room: schemas.RoomCreate, creator_id: int):
    room_code = generate_room_code()
    # 确保房间代码唯一
    while db.query(Room).filter(Room.room_code == room_code).first():
        room_code = generate_room_code()
    
    db_room = Room(
        name=room.name,
        description=room.description,
        room_code=room_code,
        creator_id=creator_id,
        status=RoomStatus.WAITING
    )
    db.add(db_room)
    db.commit()
    db.refresh(db_room)
    
    # 创建者自动加入房间
    add_participant_to_room(db, db_room.id, creator_id)
    
    return db_room

def get_room_by_code(db: Session, room_code: str):
    return db.query(Room).filter(
        and_(Room.room_code == room_code, Room.is_active == True)
    ).first()

def get_room_by_id(db: Session, room_id: int):
    return db.query(Room).filter(
        and_(Room.id == room_id, Room.is_active == True)
    ).first()

def update_room(db: Session, room_id: int, room_update: schemas.RoomUpdate):
    room = get_room_by_id(db, room_id)
    if room:
        print(f"🔧 UPDATE ROOM - room_id: {room_id}, before: story='{room.current_story}', ticket='{room.current_ticket}'")
        if room_update.status is not None:
            room.status = room_update.status
            print(f"🔧 Updated status to: {room_update.status}")
        if hasattr(room_update, 'current_story') and room_update.current_story is not None:
            room.current_story = room_update.current_story
            print(f"🔧 Updated current_story to: '{room_update.current_story}'")
        if hasattr(room_update, 'current_ticket') and room_update.current_ticket is not None:
            room.current_ticket = room_update.current_ticket
            print(f"🔧 Updated current_ticket to: '{room_update.current_ticket}'")
        room.updated_at = datetime.now()
        db.commit()
        db.refresh(room)
        print(f"🔧 AFTER UPDATE - room {room.id}, current_story: '{room.current_story}', current_ticket: '{room.current_ticket}'")
    return room

# 房间参与者操作
def add_participant_to_room(db: Session, room_id: int, user_id: int):
    # 检查是否已经是参与者
    existing = db.query(RoomParticipant).filter(
        and_(
            RoomParticipant.room_id == room_id,
            RoomParticipant.user_id == user_id,
            RoomParticipant.is_active == True
        )
    ).first()
    
    if not existing:
        participant = RoomParticipant(
            room_id=room_id,
            user_id=user_id,
            is_active=True
        )
        db.add(participant)
        db.commit()
        db.refresh(participant)
        return participant
    return existing

def get_room_participants(db: Session, room_id: int):
    return db.query(RoomParticipant).filter(
        and_(
            RoomParticipant.room_id == room_id,
            RoomParticipant.is_active == True
        )
    ).all()

def remove_participant_from_room(db: Session, room_id: int, user_id: int):
    participant = db.query(RoomParticipant).filter(
        and_(
            RoomParticipant.room_id == room_id,
            RoomParticipant.user_id == user_id,
            RoomParticipant.is_active == True
        )
    ).first()
    
    if participant:
        participant.is_active = False
        db.commit()
    return participant

# 投票操作
def create_vote(db: Session, room_id: int, user_id: int, vote: schemas.VoteCreate):
    # 删除该用户在当前故事的旧投票
    db.query(Vote).filter(
        and_(
            Vote.room_id == room_id,
            Vote.user_id == user_id,
            Vote.story_description == vote.story_description
        )
    ).delete()
    
    # 创建新投票
    db_vote = Vote(
        room_id=room_id,
        user_id=user_id,
        story_description=vote.story_description,
        ticket_number=vote.ticket_number,
        vote_value=vote.vote_value
    )
    db.add(db_vote)
    db.commit()
    db.refresh(db_vote)
    return db_vote

def get_votes_for_story(db: Session, room_id: int, story_description: str):
    return db.query(Vote).options(joinedload(Vote.user)).filter(
        and_(
            Vote.room_id == room_id,
            Vote.story_description == story_description
        )
    ).all()

def get_latest_votes_for_room(db: Session, room_id: int):
    room = get_room_by_id(db, room_id)
    if room and room.current_story:
        return get_votes_for_story(db, room_id, room.current_story)
    return []

def get_all_votes_for_room(db: Session, room_id: int):
    """获取房间所有投票（用于调试）"""
    return db.query(Vote).options(joinedload(Vote.user)).filter(
        Vote.room_id == room_id
    ).order_by(Vote.voted_at.desc()).all()

def clear_votes_for_story(db: Session, room_id: int, story_description: str):
    db.query(Vote).filter(
        and_(
            Vote.room_id == room_id,
            Vote.story_description == story_description
        )
    ).delete()
    db.commit()

# 票号相关查询
def get_votes_by_ticket(db: Session, room_id: int, ticket_number: str):
    """获取特定票号的所有投票"""
    return db.query(Vote).options(joinedload(Vote.user)).filter(
        and_(
            Vote.room_id == room_id,
            Vote.ticket_number == ticket_number
        )
    ).order_by(Vote.voted_at.desc()).all()

def get_ticket_voting_history(db: Session, room_id: int):
    """获取房间所有票号的投票历史，按票号分组"""
    from sqlalchemy import func
    
    # 简化查询：按故事描述分组，显示所有投票历史
    ticket_stats = db.query(
        func.coalesce(Vote.ticket_number, 'No Ticket').label('ticket_number'),
        Vote.story_description,
        func.count(Vote.id).label('vote_count'),
        func.max(Vote.voted_at).label('last_voted')
    ).filter(
        Vote.room_id == room_id
    ).group_by(
        Vote.ticket_number, 
        Vote.story_description
    ).order_by(
        func.max(Vote.voted_at).desc()
    ).all()
    
    print(f"🗂️ Found {len(ticket_stats)} story groups in history for room {room_id}")
    for stat in ticket_stats:
        print(f"🗂️   - Ticket: '{stat.ticket_number}', Story: '{stat.story_description}', Votes: {stat.vote_count}")
    
    result = []
    for stat in ticket_stats:
        # 获取该票号的具体投票详情
        if stat.ticket_number == 'No Ticket':
            # 对于没有票号的记录，按故事描述查询
            votes = db.query(Vote).options(joinedload(Vote.user)).filter(
                and_(
                    Vote.room_id == room_id,
                    Vote.ticket_number.is_(None),
                    Vote.story_description == stat.story_description
                )
            ).order_by(Vote.voted_at.desc()).all()
        else:
            votes = get_votes_by_ticket(db, room_id, stat.ticket_number)
            
        vote_details = [
            {
                "username": vote.user.username,
                "vote_value": vote.vote_value,
                "voted_at": vote.voted_at.isoformat()
            }
            for vote in votes
        ]
        
        result.append({
            "ticket_number": stat.ticket_number,
            "story_description": stat.story_description,
            "vote_count": stat.vote_count,
            "last_voted": stat.last_voted.isoformat(),
            "votes": vote_details
        })
    
    return result
