# VS Code Flutter 开发环境配置

## 必需插件

在VS Code中安装以下插件：

### 1. Flutter 插件
- 插件名称：**Flutter**
- 发布者：Dart Code
- 功能：Flutter开发支持、语法高亮、调试等

### 2. Dart 插件
- 插件名称：**Dart**
- 发布者：Dart Code
- 功能：Dart语言支持（通常随Flutter插件自动安装）

## 安装步骤
1. 打开VS Code
2. 按 `Ctrl+Shift+X` 打开扩展面板
3. 搜索 "Flutter" 并安装
4. 搜索 "Dart" 并安装（如果没有自动安装）

## 验证配置
1. 按 `Ctrl+Shift+P` 打开命令面板
2. 输入 "Flutter: New Project" 查看是否有Flutter命令
3. 输入 "Dart: Get Dependencies" 查看是否有Dart命令

## 推荐设置

在VS Code的设置中添加以下配置：
```json
{
    "dart.flutterSdkPath": "C:\\flutter\\flutter",
    "dart.debugExternalPackageLibraries": true,
    "dart.debugSdkLibraries": true
}
```

## 开发环境就绪！
配置完成后就可以开始Flutter开发了。
