import 'dart:convert';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart'; // <-- REQUIRED IMPORT
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:permission_handler/permission_handler.dart' as OpenAppSettings;
import 'package:photo_view/photo_view.dart';

Future<bool> _requestDownloadPermission() async {
  if (Platform.isIOS) return true;
  if (Platform.isAndroid) {
    final deviceInfo = await DeviceInfoPlugin().androidInfo;
    if (deviceInfo.version.sdkInt >= 33) {
      print("Android 13+ detected. No permission needed.");
      return true;
    }
    final status = await Permission.storage.request();
    print("Older Android detected. Permission status: ${status}");
    return status.isGranted;
  }
  return true;
}

void _showPermissionBanner(BuildContext context) {
  ScaffoldMessenger.of(context).hideCurrentMaterialBanner();
  ScaffoldMessenger.of(context).showMaterialBanner(
    MaterialBanner(
      padding: const EdgeInsets.all(12),
      content: const Text(
        'Storage permission is required to download files. Please enable it in settings.',
      ),
      leading: const Icon(Icons.warning_amber_rounded),
      backgroundColor:
          Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.9),
      actions: <Widget>[
        TextButton(
          child: const Text('OPEN SETTINGS'),
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentMaterialBanner();
            OpenAppSettings.openAppSettings();
          },
        ),
        TextButton(
          child: const Text('DISMISS'),
          onPressed: () =>
              ScaffoldMessenger.of(context).hideCurrentMaterialBanner(),
        ),
      ],
    ),
  );
}

List<String> parseUrlsFromJsonString(String? jsonString) {
  if (jsonString == null || jsonString.isEmpty || jsonString == "null") {
    return [];
  }
  try {
    final decodedList = json.decode(jsonString) as List<dynamic>;
    return decodedList.map((item) => item.toString()).toList();
  } catch (e) {
    print('Error decoding URL JSON string: $e');
    return [];
  }
}

class FileItem {
  final String pathOrUrl;
  final String name;

  FileItem({required this.pathOrUrl, required this.name});
}

class AttachmentListPage extends StatelessWidget {
  final List<String> fileUrls;

  const AttachmentListPage({Key? key, required this.fileUrls})
      : super(key: key);

  Future<void> _downloadFile(BuildContext context, FileItem item) async {
    print("--- Download Process Started for ${item.name} ---");

    final bool hasPermission = await _requestDownloadPermission();
    if (!hasPermission) {
      print("Permission denied. Showing banner.");
      if (context.mounted) _showPermissionBanner(context);
      return;
    }

    if (context.mounted)
      ScaffoldMessenger.of(context).hideCurrentMaterialBanner();

    Directory? dir;
    try {
      dir = await getDownloadsDirectory();
      if (dir == null) {
        print("ERROR: Downloads directory is null.");
        if (context.mounted)
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Could not find the downloads directory.')));
        return;
      }
      print("Downloads directory found: ${dir.path}");
    } catch (e) {
      print("ERROR getting downloads directory: $e");
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error finding downloads folder: $e')));
      return;
    }

    final savePath = '${dir.path}/${item.name}';
    print("File will be saved to: $savePath");
    if (context.mounted)
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Downloading ${item.name}...')));

    try {
      print("Starting Dio download from URL: ${item.pathOrUrl}");
      await Dio().download(item.pathOrUrl, savePath);
      print("--- Download Successful! ---");
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Download complete!'),
            action: SnackBarAction(
                label: 'OPEN', onPressed: () => OpenFilex.open(savePath)),
          ),
        );
      }
    } catch (e) {
      print("--- DIO DOWNLOAD FAILED ---");
      print("Error: $e");
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Download failed. See debug console for details.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final List<FileItem> fileItems = fileUrls.map((url) {
      try {
        return FileItem(pathOrUrl: url, name: Uri.parse(url).pathSegments.last);
      } catch (e) {
        return FileItem(pathOrUrl: url, name: 'Invalid file name');
      }
    }).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        scrolledUnderElevation: 0.0,
        title: Text('Attachments (${fileItems.length})'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        itemCount: fileItems.length,
        itemBuilder: (context, index) {
          final item = fileItems[index];
          final isPdf = item.name.toLowerCase().endsWith('.pdf');

          return Card(
            color: const Color.fromARGB(255, 215, 253, 250),
            elevation: 1,
            clipBehavior: Clip.antiAlias,
            margin: const EdgeInsets.symmetric(vertical: 8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8)),
                    child: Icon(
                      isPdf
                          ? Icons.picture_as_pdf_rounded
                          : Icons.image_rounded,
                      color: colorScheme.onSecondaryContainer,
                    ),
                  ),
                  title: Text(
                    item.name,
                    style: textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                Divider(height: 1, color: colorScheme.outlineVariant),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.visibility_outlined, size: 20),
                        label: const Text('VIEW'),
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => FileViewerGalleryPage(
                                items: fileItems, initialIndex: index),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton.icon(
                        icon: const Icon(Icons.download_outlined, size: 20),
                        label: const Text('DOWNLOAD'),
                        onPressed: () => _downloadFile(context, item),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

enum FileType { image, pdf, unknown }

class FileViewerGalleryPage extends StatefulWidget {
  final List<FileItem> items;
  final int initialIndex;

  const FileViewerGalleryPage(
      {Key? key, required this.items, this.initialIndex = 0})
      : super(key: key);

  @override
  _FileViewerGalleryPageState createState() => _FileViewerGalleryPageState();
}

class _FileViewerGalleryPageState extends State<FileViewerGalleryPage> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  FileType _determineFileType(String path) {
    final uri = Uri.parse(path.toLowerCase());
    if (uri.path.endsWith('.pdf')) return FileType.pdf;
    if (uri.path.endsWith('.jpg') ||
        uri.path.endsWith('.jpeg') ||
        uri.path.endsWith('.png') ||
        uri.path.endsWith('.gif')) return FileType.image;
    return FileType.unknown;
  }

  Future<void> _downloadFile() async {
    final item = widget.items[_currentIndex];
    print("--- Download Process Started from Viewer for ${item.name} ---");

    // 1. Request permission using the smart helper function.
    final bool hasPermission = await _requestDownloadPermission();
    if (!hasPermission) {
      print("Permission denied. Showing banner.");
      if (context.mounted) _showPermissionBanner(context);
      return;
    }

    if (context.mounted)
      ScaffoldMessenger.of(context).hideCurrentMaterialBanner();

    // 2. Get downloads directory
    Directory? dir;
    try {
      dir = await getDownloadsDirectory();
      if (dir == null) {
        print("ERROR: Downloads directory is null.");
        if (context.mounted)
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Could not find the downloads directory.')));
        return;
      }
      print("Downloads directory found: ${dir.path}");
    } catch (e) {
      print("ERROR getting downloads directory: $e");
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error finding downloads folder: $e')));
      return;
    }

    // 3. Prepare the save path and start download
    final savePath = '${dir.path}/${item.name}';
    print("File will be saved to: $savePath");
    if (context.mounted)
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Downloading ${item.name}...')));

    try {
      print("Starting Dio download from URL: ${item.pathOrUrl}");
      await Dio().download(item.pathOrUrl, savePath);
      print("--- Download Successful! ---");
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Download complete!'),
            action: SnackBarAction(
                label: 'OPEN', onPressed: () => OpenFilex.open(savePath)),
          ),
        );
      }
    } catch (e) {
      print("--- DIO DOWNLOAD FAILED ---");
      print("Error: $e");
      if (context.mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Download failed. See debug console for details.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentItem =
        widget.items.isNotEmpty ? widget.items[_currentIndex] : null;
    final isRemoteFile = currentItem != null &&
        Uri.parse(currentItem.pathOrUrl).scheme.startsWith('http');

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        scrolledUnderElevation: 0.0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(currentItem?.name ?? 'File Viewer',
                overflow: TextOverflow.ellipsis),
            if (widget.items.length > 1)
              Text('${_currentIndex + 1} of ${widget.items.length}',
                  style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        actions: [
          if (isRemoteFile)
            IconButton(
                icon: const Icon(Icons.download_outlined),
                tooltip: 'Download File',
                onPressed: _downloadFile),
        ],
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: widget.items.length,
        onPageChanged: (index) => setState(() => _currentIndex = index),
        itemBuilder: (context, index) =>
            _buildViewerForItem(widget.items[index]),
      ),
    );
  }

  Widget _buildViewerForItem(FileItem item) {
    final fileType = _determineFileType(item.pathOrUrl);
    final isLocalFile = !Uri.parse(item.pathOrUrl).scheme.startsWith('http');

    switch (fileType) {
      case FileType.image:
        return PhotoView(
          imageProvider: isLocalFile
              ? FileImage(File(item.pathOrUrl))
              : NetworkImage(item.pathOrUrl) as ImageProvider,
          loadingBuilder: (context, event) =>
              const Center(child: CircularProgressIndicator()),
          errorBuilder: (context, error, stackTrace) => const Center(
              child: Icon(Icons.broken_image, size: 50, color: Colors.white54)),
        );
      case FileType.pdf:
        return isLocalFile
            ? _PdfViewer(key: Key(item.pathOrUrl), filePath: item.pathOrUrl)
            : _NetworkPdfViewer(key: Key(item.pathOrUrl), url: item.pathOrUrl);
      case FileType.unknown:
        return const Center(child: Text('Unsupported File Type'));
    }
  }
}

// ----- HELPER WIDGETS FOR PDF VIEWING (UNCHANGED)-----
class _NetworkPdfViewer extends StatefulWidget {
  final String url;
  const _NetworkPdfViewer({Key? key, required this.url}) : super(key: key);
  @override
  __NetworkPdfViewerState createState() => __NetworkPdfViewerState();
}

class __NetworkPdfViewerState extends State<_NetworkPdfViewer> {
  String? _localPath;
  bool _isLoading = true;
  String? _error;
  @override
  void initState() {
    super.initState();
    _loadPdf();
  }

  Future<void> _loadPdf() async {
    try {
      final dir = await getTemporaryDirectory();
      final fileName = Uri.parse(widget.url).pathSegments.last;
      final localPath = '${dir.path}/$fileName';
      final file = File(localPath);
      if (!await file.exists()) {
        await Dio().download(widget.url, localPath);
      }
      if (mounted)
        setState(() {
          _localPath = localPath;
          _isLoading = false;
        });
    } catch (e) {
      if (mounted)
        setState(() {
          _error = 'Failed to load PDF: $e';
          _isLoading = false;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_error != null)
      return Center(child: Text(_error!, textAlign: TextAlign.center));
    return _localPath != null
        ? _PdfViewer(filePath: _localPath!)
        : const Center(child: Text('Could not display PDF.'));
  }
}

class _PdfViewer extends StatefulWidget {
  final String filePath;
  const _PdfViewer({Key? key, required this.filePath}) : super(key: key);
  @override
  __PdfViewerState createState() => __PdfViewerState();
}

class __PdfViewerState extends State<_PdfViewer> {
  int _totalPages = 0;
  int _currentPage = 0;
  PDFViewController? _pdfController;
  @override
  Widget build(BuildContext context) {
    return Stack(children: [
      PDFView(
        filePath: widget.filePath,
        onRender: (pages) => setState(() => _totalPages = pages ?? 0),
        onViewCreated: (controller) => _pdfController = controller,
        onPageChanged: (page, total) =>
            setState(() => _currentPage = page ?? 0),
        onError: (error) => print('PDFView Error: $error'),
      ),
      if (_totalPages > 1)
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            color: Colors.black.withOpacity(0.5),
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                      icon: const Icon(Icons.chevron_left, color: Colors.white),
                      onPressed: _currentPage > 0
                          ? () => _pdfController?.setPage(_currentPage - 1)
                          : null),
                  Text('Page ${_currentPage + 1} of $_totalPages',
                      style:
                          const TextStyle(color: Colors.white, fontSize: 16)),
                  IconButton(
                      icon:
                          const Icon(Icons.chevron_right, color: Colors.white),
                      onPressed: _currentPage < _totalPages - 1
                          ? () => _pdfController?.setPage(_currentPage + 1)
                          : null),
                ]),
          ),
        ),
    ]);
  }
}
