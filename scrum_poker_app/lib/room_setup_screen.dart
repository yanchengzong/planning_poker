import 'package:flutter/material.dart';
import 'api_service.dart';
import 'planning_poker_screen.dart';

class RoomSetupScreen extends StatefulWidget {
  const RoomSetupScreen({super.key});

  @override
  State<RoomSetupScreen> createState() => _RoomSetupScreenState();
}

class _RoomSetupScreenState extends State<RoomSetupScreen> {
  final _usernameController = TextEditingController();
  final _roomNameController = TextEditingController();
  final _roomCodeController = TextEditingController();
  bool _isLoading = false;
  
  @override
  void dispose() {
    _usernameController.dispose();
    _roomNameController.dispose();
    _roomCodeController.dispose();
    super.dispose();
  }
  
  Future<void> _createRoom() async {
    if (_usernameController.text.trim().isEmpty || 
        _roomNameController.text.trim().isEmpty) {
      _showError('请填写用户名和房间名称');
      return;
    }
    
    setState(() {
      _isLoading = true;
    });
    
    try {
      final result = await ApiService.createRoom(
        roomName: _roomNameController.text.trim(),
        creatorUsername: _usernameController.text.trim(),
        description: '敏捷估值房间',
      );
      
      final roomCode = result['room_code'];
      
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => PlanningPokerScreen(
              roomCode: roomCode,
              username: _usernameController.text.trim(),
              isCreator: true,
            ),
          ),
        );
      }
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
  
  Future<void> _joinRoom() async {
    if (_usernameController.text.trim().isEmpty || 
        _roomCodeController.text.trim().isEmpty) {
      _showError('请填写用户名和房间代码');
      return;
    }
    
    setState(() {
      _isLoading = true;
    });
    
    try {
      await ApiService.joinRoom(
        roomCode: _roomCodeController.text.trim().toUpperCase(),
        username: _usernameController.text.trim(),
      );
      
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => PlanningPokerScreen(
              roomCode: _roomCodeController.text.trim().toUpperCase(),
              username: _usernameController.text.trim(),
              isCreator: false,
            ),
          ),
        );
      }
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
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
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Planning Poker'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 标题
            const Icon(
              Icons.groups,
              size: 80,
              color: Colors.blue,
            ),
            const SizedBox(height: 20),
            
            const Text(
              '敏捷Planning Poker',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            
            const SizedBox(height: 10),
            
            const Text(
              '团队协作估值工具',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
            
            const SizedBox(height: 40),
            
            // 用户名输入
            TextField(
              controller: _usernameController,
              decoration: const InputDecoration(
                labelText: '您的用户名',
                prefixIcon: Icon(Icons.person),
                border: OutlineInputBorder(),
              ),
              enabled: !_isLoading,
            ),
            
            const SizedBox(height: 30),
            
            // 创建房间部分
            Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.add_home, color: Colors.green),
                        const SizedBox(width: 8),
                        Text(
                          '创建新房间',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 16),
                    
                    TextField(
                      controller: _roomNameController,
                      decoration: const InputDecoration(
                        labelText: '房间名称',
                        prefixIcon: Icon(Icons.meeting_room),
                        border: OutlineInputBorder(),
                      ),
                      enabled: !_isLoading,
                    ),
                    
                    const SizedBox(height: 16),
                    
                    ElevatedButton.icon(
                      onPressed: _isLoading ? null : _createRoom,
                      icon: _isLoading 
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.create),
                      label: Text(_isLoading ? '创建中...' : '创建房间'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // 加入房间部分
            Card(
              elevation: 4,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.login, color: Colors.blue),
                        const SizedBox(width: 8),
                        Text(
                          '加入现有房间',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Colors.blue,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    
                    const SizedBox(height: 16),
                    
                    TextField(
                      controller: _roomCodeController,
                      decoration: const InputDecoration(
                        labelText: '房间代码',
                        prefixIcon: Icon(Icons.key),
                        border: OutlineInputBorder(),
                        hintText: '输入6位房间代码',
                      ),
                      enabled: !_isLoading,
                      textCapitalization: TextCapitalization.characters,
                      maxLength: 6,
                    ),
                    
                    const SizedBox(height: 16),
                    
                    ElevatedButton.icon(
                      onPressed: _isLoading ? null : _joinRoom,
                      icon: _isLoading 
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.login),
                      label: Text(_isLoading ? '加入中...' : '加入房间'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const Spacer(),
            
            // 底部信息
            const Text(
              '© 2024 Planning Poker - 为敏捷团队而生',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
