# Flutter Windows 11 手动安装指南

## 1. Flutter SDK 下载地址

### 官方下载地址
- **Flutter官网**: https://flutter.dev/docs/get-started/install/windows
- **最新稳定版直接下载链接**: https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.16.5-stable.zip
- **其他版本选择**: https://flutter.dev/docs/development/tools/sdk/releases

### 备用下载地址（如果官网速度慢）
- **Flutter中国镜像**: https://flutter-io.cn/
- **GitHub Release**: https://github.com/flutter/flutter/releases

## 2. 系统要求

确保您的Windows 11系统满足以下要求：
- Windows 10 或更高版本 (64-bit) ✅
- 至少 2.8 GB 磁盘空间
- PowerShell 5.0 或更新版本

## 3. 手动安装步骤

### 第一步：下载Flutter SDK
1. 访问上述下载链接
2. 下载 `flutter_windows_3.16.5-stable.zip` 文件
3. 文件大小约 1.2 GB，请耐心等待下载完成

### 第二步：解压Flutter SDK
1. 创建一个目录，比如 `C:\flutter`
2. 将下载的zip文件解压到该目录
3. 解压后应该有路径 `C:\flutter\flutter\`

### 第三步：配置环境变量
1. 打开系统设置 → 系统 → 高级系统设置 → 环境变量
2. 在"用户变量"中找到 `Path` 变量，点击"编辑"
3. 点击"新建"，添加 `C:\flutter\flutter\bin`
4. 点击"确定"保存设置

### 第四步：验证安装
1. 重新打开 PowerShell 或 Command Prompt
2. 运行命令：`flutter --version`
3. 应该看到Flutter版本信息

### 第五步：运行Flutter Doctor
运行以下命令检查开发环境：
```bash
flutter doctor
```

## 4. 可能需要的附加工具

根据 `flutter doctor` 的输出，您可能还需要安装：

### Android Studio（推荐）
- 下载地址：https://developer.android.com/studio
- 用于Android开发和模拟器

### VS Code插件
安装以下VS Code插件：
- Flutter (官方插件)
- Dart (官方插件)

### Git（如果没有安装）
- 下载地址：https://git-scm.com/download/win

## 5. 验证命令

安装完成后，在PowerShell中运行以下命令验证：
```bash
flutter --version
flutter doctor
flutter doctor -v
```

## 6. 下一步

安装完成后，您就可以：
1. 创建新的Flutter项目
2. 在VS Code中开发Flutter应用
3. 运行和调试应用

---

**注意**：如果下载速度慢，建议使用Flutter中国镜像或者考虑使用代理。
