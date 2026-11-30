import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

void main() => runApp(const PHDownloaderApp());

class PHDownloaderApp extends StatelessWidget {
  const PHDownloaderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'P站视频下载管理器',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xFFEC407A),
        scaffoldBackgroundColor: const Color(0xFF111318),
        cardTheme: CardThemeData(
          color: const Color(0xFF1B1F27),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
      ),
      home: const DownloadHomePage(),
    );
  }
}

class DownloadHomePage extends StatefulWidget {
  const DownloadHomePage({super.key});

  @override
  State<DownloadHomePage> createState() => _DownloadHomePageState();
}

class _DownloadHomePageState extends State<DownloadHomePage> {
  final _urlController = TextEditingController();
  final List<String> _history = [];
  double? _progress;
  String _status = '粘贴经授权可下载的媒体直链开始下载';
  bool _busy = false;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _download() async {
    final uri = Uri.tryParse(_urlController.text.trim());
    if (uri == null || !{'http', 'https'}.contains(uri.scheme) || uri.host.isEmpty) {
      setState(() => _status = '请输入有效的 HTTP/HTTPS 媒体直链');
      return;
    }
    setState(() {
      _busy = true;
      _progress = 0;
      _status = '正在下载…';
    });
    try {
      final dir = await getApplicationDocumentsDirectory();
      final name = uri.pathSegments.isNotEmpty && uri.pathSegments.last.contains('.')
          ? uri.pathSegments.last
          : 'video_${DateTime.now().millisecondsSinceEpoch}.mp4';
      final safeName = name.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      final target = File('${dir.path}/$safeName');
      final temporary = File('${target.path}.part');
      if (await temporary.exists()) await temporary.delete();
      final response = await Dio().download(
        uri.toString(),
        temporary.path,
        options: Options(
          followRedirects: true,
          receiveTimeout: const Duration(minutes: 10),
          headers: const {'Accept': 'video/*,application/octet-stream'},
        ),
        onReceiveProgress: (received, total) {
          if (mounted && total > 0) setState(() => _progress = received / total);
        },
      );
      final contentType = response.headers.value(Headers.contentTypeHeader)?.toLowerCase() ?? '';
      final isMedia = contentType.startsWith('video/') ||
          contentType.contains('application/octet-stream') ||
          contentType.contains('application/mp4');
      if (!isMedia) {
        await temporary.delete();
        throw const FormatException('服务器返回的不是可识别的视频文件。请使用网站明确授权的媒体直链。');
      }
      if (await target.exists()) await target.delete();
      final saved = await temporary.rename(target.path);
      if (!mounted) return;
      setState(() {
        _history.insert(0, saved.path);
        _status = '下载完成：${saved.path}';
        _progress = 1;
      });
    } on DioException catch (e) {
      if (mounted) setState(() => _status = '下载失败：${e.message ?? '网络错误'}');
    } catch (e) {
      if (mounted) setState(() => _status = '下载失败：$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('PH Video Downloader'),
        actions: [
          IconButton(
            tooltip: '项目说明',
            onPressed: () => showAboutDialog(
              context: context,
              applicationName: 'P站视频下载管理器',
              applicationVersion: '1.0.0',
              children: const [
                Text('仅下载你有权保存且来源明确允许下载的媒体直链。不会解析普通站点页面或绕过 DRM、付费、登录及访问控制。'),
              ],
            ),
            icon: const Icon(Icons.info_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(children: [
                    Icon(Icons.download_for_offline, size: 28),
                    SizedBox(width: 10),
                    Text('添加下载任务', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                  ]),
                  const SizedBox(height: 8),
                  const Text('输入网站明确提供给你的授权下载地址。普通视频页面链接不能作为媒体直链。', style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _urlController,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      hintText: 'https://example.com/authorized-video.mp4',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.link),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _download,
                      icon: const Icon(Icons.download),
                      label: Text(_busy ? '下载中…' : '开始下载'),
                    ),
                  ),
                  if (_progress != null) ...[
                    const SizedBox(height: 14),
                    LinearProgressIndicator(value: _progress),
                  ],
                  const SizedBox(height: 10),
                  Text(_status, style: const TextStyle(color: Colors.white70)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text('下载记录', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (_history.isEmpty)
            const Card(child: Padding(padding: EdgeInsets.all(18), child: Text('暂无下载记录', style: TextStyle(color: Colors.white60))))
          else
            ..._history.map((path) => Card(
              child: ListTile(
                leading: const Icon(Icons.video_file),
                title: Text(path.split(Platform.pathSeparator).last, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(path, maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
            )),
          const SizedBox(height: 16),
          const Text('提示：本版本是跨平台基础版。Pornhub 普通页面不会被抓取或破解；请使用创作者/平台明确授权的下载链接。', style: TextStyle(color: Colors.white54, fontSize: 12)),
        ],
      ),
    );
  }
}
