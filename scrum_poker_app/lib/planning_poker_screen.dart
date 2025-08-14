import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'api_service.dart';
import 'dart:async';

class PlanningPokerScreen extends StatefulWidget {
  final String roomCode;
  final String username;
  final bool isCreator;

  const PlanningPokerScreen({
    super.key,
    required this.roomCode,
    required this.username,
    required this.isCreator,
  });

  @override
  State<PlanningPokerScreen> createState() => _PlanningPokerScreenState();
}

class _PlanningPokerScreenState extends State<PlanningPokerScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _storyController = TextEditingController();
  final TextEditingController _ticketController = TextEditingController();
  
  String? selectedCard;
  bool showResults = false;
  bool isLoading = false;
  String currentStory = "作为用户，我希望能够登录系统，以便访问个人账户";
  String currentTicket = ""; // 当前ticket号
  Map<String, String> teamVotes = {};
  List<String> onlineUsers = [];
  List<Map<String, dynamic>> ticketHistory = []; // 票号历史
  
  // Planning Poker 标准卡片值
  final List<String> pokerCards = [
    '0', '1', '2', '3', '5', '8', '13', '21', '34', '55', '89', '?', '☕'
  ];
  
  StreamSubscription? _wsSubscription;

  @override
  void initState() {
    super.initState();
    _initializeRoom();
    _connectWebSocket();
  }
  
  @override
  void dispose() {
    _storyController.dispose();
    _ticketController.dispose();
    _wsSubscription?.cancel();
    _apiService.disconnect();
    super.dispose();
  }
  
  Future<void> _initializeRoom() async {
    setState(() {
      isLoading = true;
    });
    
    try {
      final roomInfo = await ApiService.getRoomInfo(widget.roomCode);
      setState(() {
        currentStory = roomInfo['current_story'] ?? currentStory;
        showResults = roomInfo['status'] == 'revealed';
      });
    } catch (e) {
      _showError('获取房间信息失败: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }
  
  void _connectWebSocket() {
    _apiService.connectWebSocket(widget.roomCode, widget.username);
    
    _wsSubscription = _apiService.messageStream?.listen((message) {
      if (!mounted) return;
      
      final type = message['type'];
      final data = message['data'];
      
      switch (type) {
        case 'vote_cast':
          print('🗳️ Received vote_cast: $data'); // 调试信息
          setState(() {
            teamVotes[data['username']] = data['vote_value'];
            // 确保显示结果按钮在有投票时可用
            showResults = false;
            print('🗳️ Updated teamVotes: $teamVotes'); // 调试信息
          });
          break;
          
        case 'votes_revealed':
          print('Received votes_revealed message: $data'); // 调试信息
          // 只有房主才能看到投票结果
          if (widget.isCreator) {
            setState(() {
              showResults = true;
              // 保留现有投票，然后添加新的投票结果
              final Map<String, String> newVotes = {};
              if (data['votes'] != null) {
                for (var vote in data['votes']) {
                  newVotes[vote['username']] = vote['vote_value'];
                }
              }
              print('Processed votes: $newVotes'); // 调试信息
              teamVotes.clear();
              teamVotes.addAll(newVotes);
            });
          } else {
            // 非房主只显示投票已结束的提示
            setState(() {
              showResults = true;
              // 不显示具体投票内容
            });
            _showMessage('房主已查看投票结果');
          }
          break;
          
        case 'new_story':
          print('📝 Received new_story: $data'); // 调试信息
          setState(() {
            currentStory = data['story'];
            currentTicket = data['ticket'] ?? '';
            selectedCard = null;
            showResults = false;
            teamVotes.clear();
            print('📝 Cleared teamVotes for new story'); // 调试信息
          });
          break;
          
        case 'votes_reset':
          setState(() {
            selectedCard = null;
            showResults = false;
            teamVotes.clear();
          });
          break;
          
        case 'user_joined':
          if (!onlineUsers.contains(data['username'])) {
            setState(() {
              onlineUsers.add(data['username']);
            });
          }
          _showMessage('${data['username']} 加入了房间');
          break;
          
        case 'user_left':
          setState(() {
            onlineUsers.remove(data['username']);
            teamVotes.remove(data['username']);
          });
          _showMessage('${data['username']} 离开了房间');
          break;
      }
    });
  }

  Future<void> _selectCard(String cardValue) async {
    setState(() {
      selectedCard = cardValue;
      isLoading = true;
    });
    
    try {
      await ApiService.castVote(
        roomCode: widget.roomCode,
        username: widget.username,
        voteValue: cardValue,
        storyDescription: currentStory,
      );
      
      setState(() {
        teamVotes[widget.username] = cardValue;
        showResults = false; // 确保重置显示状态
        isLoading = false; // 立即重置加载状态
      });
    } catch (e) {
      _showError('投票失败: $e');
      setState(() {
        selectedCard = null;
        isLoading = false;
      });
    }
  }

  Future<void> _revealResults() async {
    print('🔍 _revealResults called - teamVotes: $teamVotes, showResults: $showResults');
    
    setState(() {
      isLoading = true;
    });
    
    try {
      await ApiService.revealVotes(widget.roomCode);
      print('🔍 API call successful, waiting for WebSocket response...');
      // WebSocket会处理状态更新
    } catch (e) {
      print('🔍 API call failed: $e');
      _showError('显示结果失败: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _resetVoting() async {
    setState(() {
      isLoading = true;
    });
    
    try {
      await ApiService.resetVoting(widget.roomCode);
      // WebSocket会处理状态更新
    } catch (e) {
      _showError('重置投票失败: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _showNewStoryDialog() async {
    _storyController.text = '';
    _ticketController.text = '';
    
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('新用户故事'),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _ticketController,
                decoration: const InputDecoration(
                  labelText: 'Ticket号 (可选)',
                  hintText: '例如: JIRA-123, US-456',
                  prefixIcon: Icon(Icons.confirmation_number),
                  border: OutlineInputBorder(),
                ),
                maxLines: 1,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _storyController,
                decoration: const InputDecoration(
                  labelText: '用户故事描述',
                  hintText: '作为...，我希望...，以便...',
                  prefixIcon: Icon(Icons.assignment),
                  border: OutlineInputBorder(),
                ),
                maxLines: 4,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () {
              final story = _storyController.text.trim();
              final ticket = _ticketController.text.trim();
              if (story.isNotEmpty) {
                Navigator.pop(context, {
                  'story': story,
                  'ticket': ticket,
                });
              }
            },
            child: const Text('开始'),
          ),
        ],
      ),
    );
    
    if (result != null && result['story']?.isNotEmpty == true) {
      setState(() {
        isLoading = true;
      });
      
      try {
        await ApiService.startNewStory(
          roomCode: widget.roomCode,
          story: result['story']!,
          ticket: result['ticket'],
        );
        // WebSocket会处理状态更新
      } catch (e) {
        _showError('开始新故事失败: $e');
      } finally {
        setState(() {
          isLoading = false;
        });
      }
    }
  }
  
  void _copyRoomCode() {
    Clipboard.setData(ClipboardData(text: widget.roomCode));
    _showMessage('房间代码已复制到剪贴板');
  }

  Future<void> _loadTicketHistory() async {
    try {
      final response = await ApiService.getTicketHistory(widget.roomCode);
      setState(() {
        ticketHistory = List<Map<String, dynamic>>.from(response['ticket_history'] ?? []);
      });
    } catch (e) {
      _showError('获取票号历史失败: $e');
    }
  }

  Future<void> _refreshVoteStatus() async {
    print('🔄 Refreshing vote status...');
    try {
      // 手动获取当前房间的投票状态
      final response = await ApiService.getRoomVotes(widget.roomCode);
      setState(() {
        final votes = response['votes'] as List? ?? [];
        teamVotes.clear();
        for (var vote in votes) {
          // API 返回的结构是 VoteResponse，用户名在 user.username 路径下
          final username = vote['user']?['username']?.toString() ?? 'Unknown';
          final voteValue = vote['vote_value']?.toString() ?? '?';
          teamVotes[username] = voteValue;
        }
        print('🔄 Refreshed teamVotes: $teamVotes');
      });
    } catch (e) {
      print('🔄 Failed to refresh vote status: $e');
      _showError('刷新投票状态失败: $e');
    }
  }

  Future<void> _showTicketHistoryDialog() async {
    await _loadTicketHistory();
    
    if (!mounted) return;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.history, color: Theme.of(context).primaryColor),
            const SizedBox(width: 8),
            const Text('票号投票历史'),
          ],
        ),
        content: SizedBox(
          width: 500,
          height: 400,
          child: ticketHistory.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.inbox, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('暂无票号投票历史', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                )
              : ListView.builder(
                  itemCount: ticketHistory.length,
                  itemBuilder: (context, index) {
                    final ticket = ticketHistory[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ExpansionTile(
                        title: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Theme.of(context).primaryColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: Theme.of(context).primaryColor.withOpacity(0.3)),
                              ),
                              child: Text(
                                ticket['ticket_number'] ?? 'No Ticket',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).primaryColor,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                ticket['story_description'] ?? '',
                                style: const TextStyle(fontSize: 14),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          '${ticket['vote_count']} 票 • ${_formatDateTime(ticket['last_voted'])}',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '投票详情:',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).primaryColor,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                ...((ticket['votes'] as List?)?.map((vote) => Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 2),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(vote['username'] ?? ''),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: _getCardColor(vote['vote_value'] ?? ''),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          vote['vote_value'] ?? '',
                                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ],
                                  ),
                                )) ?? []),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(String? dateTimeStr) {
    if (dateTimeStr == null) return '';
    try {
      final dateTime = DateTime.parse(dateTimeStr);
      return '${dateTime.month}/${dateTime.day} ${dateTime.hour}:${dateTime.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return '';
    }
  }

  Color _getCardColor(String cardValue) {
    switch (cardValue) {
      case '0':
      case '1':
      case '2':
        return Colors.green;
      case '3':
      case '5':
        return Colors.blue;
      case '8':
      case '13':
        return Colors.orange;
      case '21':
      case '34':
      case '55':
      case '89':
        return Colors.red;
      case '?':
        return Colors.purple;
      case '☕':
        return Colors.brown;
      default:
        return Colors.grey;
    }
  }
  
  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  
  void _showMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            const Text('Planning Poker'),
            Text(
              '房间: ${widget.roomCode}',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            onPressed: _showTicketHistoryDialog,
            tooltip: '票号历史',
          ),
          IconButton(
            icon: const Icon(Icons.copy),
            onPressed: _copyRoomCode,
            tooltip: '复制房间代码',
          ),
          if (widget.isCreator) ...[
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: isLoading ? null : _resetVoting,
              tooltip: '重置投票',
            ),
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: isLoading ? null : _showNewStoryDialog,
              tooltip: '新用户故事',
            ),
          ],
        ],
      ),
      body: isLoading && teamVotes.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 房间信息
                  Card(
                    color: Colors.blue.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Row(
                        children: [
                          Icon(Icons.person, color: Colors.blue.shade700),
                          const SizedBox(width: 8),
                          Text(
                            '用户: ${widget.username}',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: Colors.blue.shade800,
                            ),
                          ),
                          const Spacer(),
                          Icon(Icons.groups, color: Colors.blue.shade700),
                          const SizedBox(width: 4),
                          Text(
                            '${teamVotes.length + 1}人在线',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.blue.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // 用户故事卡片
                  Card(
                    elevation: 4,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.assignment,
                                color: Theme.of(context).primaryColor,
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                '用户故事',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (currentTicket.isNotEmpty) ...[
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).primaryColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: Theme.of(context).primaryColor.withOpacity(0.3),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.confirmation_number,
                                        size: 16,
                                        color: Theme.of(context).primaryColor,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        currentTicket,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Theme.of(context).primaryColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            currentStory,
                            style: const TextStyle(
                              fontSize: 16,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // 投票状态
                  if (selectedCard != null)
                    Card(
                      color: Colors.green.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Row(
                          children: [
                            Icon(Icons.check_circle, color: Colors.green.shade600),
                            const SizedBox(width: 8),
                            Text(
                              '您已选择: $selectedCard',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: Colors.green.shade800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  
                  const SizedBox(height: 16),
                  
                  // Planning Poker 卡片
                  const Text(
                    '选择您的估值',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  Expanded(
                    flex: 2,
                    child: GridView.builder(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 0.8,
                      ),
                      itemCount: pokerCards.length,
                      itemBuilder: (context, index) {
                        final cardValue = pokerCards[index];
                        final isSelected = selectedCard == cardValue;
                        
                        return Card(
                          elevation: isSelected ? 8 : 2,
                          color: isSelected 
                              ? _getCardColor(cardValue).withOpacity(0.9)
                              : Colors.white,
                          child: InkWell(
                            onTap: isLoading ? null : () => _selectCard(cardValue),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: isSelected
                                    ? Border.all(
                                        color: _getCardColor(cardValue),
                                        width: 3,
                                      )
                                    : null,
                              ),
                              child: Center(
                                child: Text(
                                  cardValue,
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: isSelected 
                                        ? Colors.white 
                                        : _getCardColor(cardValue),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // 调试信息（开发时显示）
                  Card(
                    color: Colors.grey.shade100,
                    child: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Text(
                        '调试: 投票数=${teamVotes.length}, 显示结果=$showResults, 加载中=$isLoading, 房主=${widget.isCreator}',
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 8),
                  
                  // 操作按钮
                  if (widget.isCreator)
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: (!showResults && !isLoading) 
                                ? _revealResults 
                                : null,
                            icon: isLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.visibility),
                            label: Text(isLoading ? '处理中...' : '显示结果'),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: isLoading ? null : _refreshVoteStatus,
                          icon: const Icon(Icons.sync),
                          tooltip: '刷新投票状态',
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.blue.shade100,
                            foregroundColor: Colors.blue,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: isLoading ? null : _resetVoting,
                            icon: const Icon(Icons.refresh),
                            label: const Text('重新投票'),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  
                  // 非房主也显示一个信息提示
                  if (!widget.isCreator && teamVotes.isNotEmpty && !showResults)
                    Card(
                      color: Colors.blue.shade50,
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Row(
                          children: [
                            Icon(Icons.info, color: Colors.blue.shade700),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Text(
                                '等待房主查看投票结果... (只有房主能看到具体投票)',
                                style: TextStyle(fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  
                  // 结果显示 - 只有房主能看到具体投票
                  if (showResults) ...[
                    const SizedBox(height: 16),
                    Card(
                      color: widget.isCreator 
                          ? Theme.of(context).colorScheme.primaryContainer
                          : Colors.grey.shade100,
                      child: Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  widget.isCreator ? Icons.poll : Icons.visibility_off,
                                  color: widget.isCreator 
                                      ? Theme.of(context).colorScheme.primary
                                      : Colors.grey.shade600,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  widget.isCreator ? '团队投票结果' : '投票已完成',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: widget.isCreator 
                                        ? null 
                                        : Colors.grey.shade700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            
                            // 房主看到所有投票结果
                            if (widget.isCreator && teamVotes.isNotEmpty) ...[
                              ...teamVotes.entries.map((entry) => Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      entry.key,
                                      style: TextStyle(
                                        fontWeight: entry.key == widget.username 
                                            ? FontWeight.bold 
                                            : FontWeight.normal,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _getCardColor(entry.value),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        entry.value,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )),
                            ]
                            
                            // 非房主只看到提示信息
                            else if (!widget.isCreator) ...[
                              Row(
                                children: [
                                  Icon(Icons.info, color: Colors.grey.shade600),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '房主正在查看投票结果。只有房主能看到具体的投票详情。',
                                      style: TextStyle(
                                        color: Colors.grey.shade700,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              if (selectedCard != null)
                                Row(
                                  children: [
                                    const Text(
                                      '您的投票: ',
                                      style: TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _getCardColor(selectedCard!),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        selectedCard!,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
