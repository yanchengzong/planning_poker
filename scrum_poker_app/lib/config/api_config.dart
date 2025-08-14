// API配置管理
class ApiConfig {
  // 开发环境配置
  static const String _devBaseUrl = 'http://localhost:8000/api/v1';
  
  // 生产环境配置 - 使用相对路径通过Nginx代理
  static const String _prodBaseUrl = '/api/v1';
  
  // 自动检测环境
  static String get baseUrl {
    // 检查是否在Web环境中
    if (identical(0, 0.0)) {
      // 这是Dart在Web环境中的检测方式
      final currentUrl = Uri.base.toString();
      
      // 如果URL包含localhost或包含端口号（开发环境特征）
      if (currentUrl.contains('localhost') || 
          currentUrl.contains(':64') || // Flutter开发服务器端口范围
          currentUrl.contains('127.0.0.1')) {
        return _devBaseUrl;
      } else {
        // 生产环境
        return _prodBaseUrl;
      }
    }
    
    // 默认返回开发环境配置
    return _devBaseUrl;
  }
  
  // WebSocket配置
  static String get wsBaseUrl {
    final httpUrl = baseUrl;
    if (httpUrl.startsWith('http://')) {
      return httpUrl.replaceFirst('http://', 'ws://').replaceFirst('/api/v1', '');
    } else if (httpUrl.startsWith('https://')) {
      return httpUrl.replaceFirst('https://', 'wss://').replaceFirst('/api/v1', '');
    } else {
      // 相对路径的情况，使用当前域名
      final currentUrl = Uri.base;
      final protocol = currentUrl.scheme == 'https' ? 'wss' : 'ws';
      return '$protocol://${currentUrl.host}${currentUrl.port != 80 && currentUrl.port != 443 ? ':${currentUrl.port}' : ''}';
    }
  }
  
  // 调试信息
  static void printConfig() {
    print('API Config:');
    print('  Current URL: ${Uri.base}');
    print('  API Base URL: $baseUrl');
    print('  WebSocket URL: $wsBaseUrl');
  }
}
