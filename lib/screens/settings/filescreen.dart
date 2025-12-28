import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucoticket/constants/constants.dart';
import 'package:lucoticket/models/routerprovider.dart';
import 'package:provider/provider.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class FileItem {
  final String name;
  final String size;
  final String type;
  final String creationTime;

  FileItem({
    required this.name,
    required this.size,
    required this.type,
    required this.creationTime,
  });

  factory FileItem.fromResponse(List<String> response) {
    final data = <String, String>{};
    for (String item in response) {
      if (item.startsWith('=name='))
        data['name'] = item.substring(6);
      else if (item.startsWith('=size='))
        data['size'] = item.substring(6);
      else if (item.startsWith('=type='))
        data['type'] = item.substring(6);
      else if (item.startsWith('=creation-time='))
        data['creation-time'] = item.substring(15);
    }
    return FileItem(
      name: data['name'] ?? '',
      size: data['size'] ?? '0',
      type: data['type'] ?? 'file',
      creationTime: data['creation-time'] ?? '',
    );
  }
}

class Filesscreen extends StatefulWidget {
  const Filesscreen({super.key});

  @override
  State<Filesscreen> createState() => _FilesscreenState();
}

class _FilesscreenState extends State<Filesscreen> {
  List<FileItem> _files = [];
  bool _isLoading = false;
  String _error = '';
  final Set<String> _downloadingFiles = {};

  @override
  void initState() {
    super.initState();
    _loadFiles();
  }

  Future<void> _loadFiles() async {
    final provider = context.read<RouterProvider>();
    if (!provider.isConnected) {
      _showMessage('Connect to router first', isError: true);
      return;
    }

    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      final responses = await provider.sendCommand('/file/print');
      if (responses == null) throw Exception('Failed to load files');

      final files = responses
          .where((response) => response.isNotEmpty && response[0] == '!re')
          .map((response) => FileItem.fromResponse(response))
          .where((file) => file.name.isNotEmpty)
          .toList();

      setState(() => _files = files);
    } catch (e) {
      setState(() => _error = e.toString());
      _showMessage('Error: ${e.toString()}', isError: true);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _downloadFile(FileItem file) async {
    if (_downloadingFiles.contains(file.name)) return;

    // Request storage permission
    if (await Permission.storage.request().isDenied) {
      _showMessage('Storage permission required', isError: true);
      return;
    }

    setState(() => _downloadingFiles.add(file.name));

    try {
      final provider = context.read<RouterProvider>();

      // Get file content from router
      final responses = await provider.sendCommand('/file/get-contents', {
        'numbers': file.name,
      });

      if (responses == null || responses.isEmpty) {
        throw Exception('Failed to download file content');
      }

      // Extract file content
      String content = '';
      for (var response in responses) {
        for (String item in response) {
          if (item.startsWith('=contents=')) {
            content = item.substring(10);
            break;
          }
        }
      }

      // Save to device
      final directory = await getExternalStorageDirectory();
      final downloadFile = File('${directory!.path}/${file.name}');
      await downloadFile.writeAsString(content);
      _showMessage('Downloaded: ${file.name}');
    } catch (e) {
      _showMessage('Download failed: ${e.toString()}', isError: true);
    } finally {
      setState(() => _downloadingFiles.remove(file.name));
    }
  }

  Future<void> _deleteFile(FileItem file) async {
    final confirmed = await _showConfirmDialog(
      'Delete File',
      'Are you sure you want to delete "${file.name}"?',
    );

    if (!confirmed) return;

    try {
      final provider = context.read<RouterProvider>();
      await provider.sendCommand('/file/remove', {'numbers': file.name});

      setState(() => _files.removeWhere((f) => f.name == file.name));
      _showMessage('Deleted: ${file.name}');
    } catch (e) {
      _showMessage('Delete failed: ${e.toString()}', isError: true);
    }
  }

  Future<bool> _showConfirmDialog(String title, String message) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title, style: GoogleFonts.titilliumWeb()),
            content: Text(message, style: GoogleFonts.titilliumWeb()),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text('Cancel', style: GoogleFonts.titilliumWeb()),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(
                  'Delete',
                  style: GoogleFonts.titilliumWeb(color: Colors.red),
                ),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.titilliumWeb(color: Colors.white),
        ),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: isError ? 4 : 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(),
      body: RefreshIndicator(
        onRefresh: _loadFiles,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _buildHeader()),
            SliverToBoxAdapter(child: _buildStatusCard()),
            if (_error.isNotEmpty) SliverToBoxAdapter(child: _buildErrorCard()),
            _buildFilesList(),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      elevation: 0,
      centerTitle: true,
      title: Text(
        'Router Files',
        style: GoogleFonts.titilliumWeb(
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios),
        onPressed: () => Navigator.pop(context),
      ),
      actions: [
        IconButton(
          icon: const Icon(CupertinoIcons.refresh),
          onPressed: _isLoading ? null : _loadFiles,
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Text(
        'Manage files stored on your router',
        style: GoogleFonts.titilliumWeb(fontSize: 16, color: Colors.grey[600]),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildStatusCard() {
    return Consumer<RouterProvider>(
      builder: (context, provider, _) {
        final isConnected = provider.isConnected;
        return Container(
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isConnected ? Colors.green.shade200 : Colors.red.shade200,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: (isConnected ? Colors.green : Colors.red).shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  isConnected
                      ? CupertinoIcons.folder_open
                      : CupertinoIcons.folder,
                  color: isConnected
                      ? Colors.green.shade600
                      : Colors.red.shade600,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isConnected ? 'Connected' : 'Not Connected',
                      style: GoogleFonts.titilliumWeb(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isConnected
                            ? Colors.green.shade700
                            : Colors.red.shade700,
                      ),
                    ),
                    if (isConnected)
                      Text(
                        '${_files.length} files found',
                        style: GoogleFonts.titilliumWeb(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                  ],
                ),
              ),
              if (_isLoading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildErrorCard() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red.shade600, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _error,
              style: GoogleFonts.titilliumWeb(
                fontSize: 14,
                color: Colors.red.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilesList() {
    if (_files.isEmpty && !_isLoading) {
      return SliverToBoxAdapter(child: _buildEmptyState());
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) => _buildFileCard(_files[index]),
          childCount: _files.length,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: discordBorder.withOpacity(0.5)),
      ),
      child: Column(
        children: [
          Icon(CupertinoIcons.folder, size: 48, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No files found',
            style: GoogleFonts.titilliumWeb(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Pull down to refresh',
            style: GoogleFonts.titilliumWeb(
              fontSize: 14,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFileCard(FileItem file) {
    final isDownloading = _downloadingFiles.contains(file.name);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: discordBorder.withOpacity(0.5)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: _buildFileIcon(file.name),
        title: Text(
          file.name,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.titilliumWeb(
            fontSize: 14,
            textBaseline: TextBaseline.alphabetic,
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              _formatFileSize(file.size),
              style: GoogleFonts.titilliumWeb(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
            Text(
              file.type,
              style: GoogleFonts.titilliumWeb(
                fontSize: 12,
                color: Colors.grey[500],
              ),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isDownloading)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              IconButton(
                icon: const Icon(CupertinoIcons.cloud_download, size: 20),
                onPressed: () => _downloadFile(file),
                color: Colors.blue.shade600,
              ),
            IconButton(
              icon: const Icon(CupertinoIcons.delete, size: 20),
              onPressed: () => _deleteFile(file),
              color: Colors.red.shade600,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFileIcon(String fileName) {
    final extension = fileName.toLowerCase().split('.').last;
    IconData icon;
    Color color;

    switch (extension) {
      case 'backup':
        icon = CupertinoIcons.archivebox;
        color = Colors.orange;
        break;
      case 'rsc':
        icon = CupertinoIcons.doc_text;
        color = Colors.blue;
        break;
      case 'log':
        icon = CupertinoIcons.list_bullet;
        color = Colors.green;
        break;
      case 'txt':
        icon = CupertinoIcons.textformat;
        color = Colors.grey;
        break;
      default:
        icon = CupertinoIcons.doc;
        color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color, size: 24),
    );
  }

  String _formatFileSize(String size) {
    final bytes = int.tryParse(size) ?? 0;
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
