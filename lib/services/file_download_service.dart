import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import '../theme/app_theme.dart';

/// Enterprise file download and native sharing utility.
/// Provides direct saving to user Downloads directory on desktop (Windows, macOS, Linux),
/// scoped storage fallback for Android, and native share/download for iOS and Web.
class FileDownloadService {
  /// Locates the user's Downloads directory across desktop and mobile platforms.
  static Future<Directory?> getDownloadsDirectory() async {
    if (kIsWeb) return null;

    try {
      if (Platform.isWindows) {
        final profile = Platform.environment['USERPROFILE'];
        if (profile != null && profile.isNotEmpty) {
          final dir = Directory('$profile\\Downloads');
          if (dir.existsSync()) return dir;
          try {
            await dir.create(recursive: true);
            return dir;
          } catch (_) {
            return Directory(profile);
          }
        }
      } else if (Platform.isMacOS || Platform.isLinux) {
        final home = Platform.environment['HOME'];
        if (home != null && home.isNotEmpty) {
          final dir = Directory('$home/Downloads');
          if (dir.existsSync()) return dir;
          try {
            await dir.create(recursive: true);
            return dir;
          } catch (_) {
            return Directory(home);
          }
        }
      } else if (Platform.isAndroid) {
        final dl = Directory('/storage/emulated/0/Download');
        if (dl.existsSync()) return dl;
        final sdDl = Directory('/sdcard/Download');
        if (sdDl.existsSync()) return sdDl;
      }
      return Directory.current;
    } catch (e) {
      debugPrint('Error resolving downloads directory: $e');
      return Directory.current;
    }
  }

  /// Cleans filename of characters illegal in filenames across OSes.
  static String sanitizeFilename(String filename) {
    return filename.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
  }

  /// Directly saves binary PDF data to the system Downloads folder.
  /// Falls back to Printing.sharePdf if direct file saving is restricted (e.g. mobile sandbox / web).
  static Future<String?> savePdfFile({
    required Uint8List bytes,
    required String filename,
  }) async {
    final cleanFilename = sanitizeFilename(filename);

    if (!kIsWeb) {
      try {
        final dir = await getDownloadsDirectory();
        if (dir != null) {
          final filePath = '${dir.path}${Platform.pathSeparator}$cleanFilename';
          final file = File(filePath);
          await file.writeAsBytes(bytes, flush: true);
          return file.path;
        }
      } catch (e) {
        debugPrint('Direct PDF write failed, falling back to share: $e');
      }
    }

    // Fallback: on Web, iOS, or restricted Android environment, use Printing.sharePdf
    try {
      await Printing.sharePdf(bytes: bytes, filename: cleanFilename);
    } catch (e) {
      debugPrint('Printing.sharePdf fallback error: $e');
    }
    return null;
  }

  /// Directly saves text data (e.g. CSV) to the system Downloads folder.
  static Future<String?> saveTextFile({
    required String text,
    required String filename,
  }) async {
    final cleanFilename = sanitizeFilename(filename);

    if (!kIsWeb) {
      try {
        final dir = await getDownloadsDirectory();
        if (dir != null) {
          final filePath = '${dir.path}${Platform.pathSeparator}$cleanFilename';
          final file = File(filePath);
          await file.writeAsString(text, flush: true);
          return file.path;
        }
      } catch (e) {
        debugPrint('Direct text write failed: $e');
      }
    }
    return null;
  }

  /// Opens the downloaded file with the default system application.
  static Future<void> openFile(String filePath) async {
    if (kIsWeb) return;
    try {
      if (Platform.isWindows) {
        await Process.run('cmd.exe', ['/c', 'start', '', filePath], runInShell: true);
      } else if (Platform.isMacOS) {
        await Process.run('open', [filePath]);
      } else if (Platform.isLinux) {
        await Process.run('xdg-open', [filePath]);
      }
    } catch (e) {
      debugPrint('Error opening file $filePath: $e');
    }
  }

  /// Reveals the downloaded file in the system file manager (File Explorer / Finder).
  static Future<void> showInFolder(String filePath) async {
    if (kIsWeb) return;
    try {
      if (Platform.isWindows) {
        await Process.run('explorer.exe', ['/select,', filePath]);
      } else if (Platform.isMacOS) {
        await Process.run('open', ['-R', filePath]);
      } else if (Platform.isLinux) {
        final folder = File(filePath).parent.path;
        await Process.run('xdg-open', [folder]);
      }
    } catch (e) {
      debugPrint('Error revealing file in folder $filePath: $e');
    }
  }

  /// Directly downloads the PDF and shows a SnackBar with OPEN and OPEN FOLDER actions.
  static Future<String?> downloadPdfAndNotify(
    BuildContext context, {
    required Uint8List bytes,
    required String filename,
    String? title,
  }) async {
    final savedPath = await savePdfFile(bytes: bytes, filename: filename);

    if (!context.mounted) return savedPath;

    if (savedPath != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Downloaded to Downloads folder!',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      filename,
                      style: const TextStyle(fontSize: 11, color: Colors.white70),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ],
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF16A34A), // Emerald Green
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'OPEN',
            textColor: Colors.white,
            onPressed: () => openFile(savedPath),
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$filename is ready to share or save.'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppTheme.primary,
        ),
      );
    }
    return savedPath;
  }

  /// Displays a comprehensive PDF options modal allowing instant Download, Preview/Print, or Sharing.
  static void showPdfExportSheet(
    BuildContext context, {
    required Uint8List bytes,
    required String filename,
    required String documentTitle,
    String? documentSubtitle,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return _PdfExportActionModal(
          bytes: bytes,
          filename: filename,
          documentTitle: documentTitle,
          documentSubtitle: documentSubtitle,
        );
      },
    );
  }
}

class _PdfExportActionModal extends StatefulWidget {
  final Uint8List bytes;
  final String filename;
  final String documentTitle;
  final String? documentSubtitle;

  const _PdfExportActionModal({
    required this.bytes,
    required this.filename,
    required this.documentTitle,
    this.documentSubtitle,
  });

  @override
  State<_PdfExportActionModal> createState() => _PdfExportActionModalState();
}

class _PdfExportActionModalState extends State<_PdfExportActionModal> {
  bool _isDownloading = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.black12,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEE2E2), // Red 100
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.picture_as_pdf_rounded,
                  color: Color(0xFFDC2626), // Red 600
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.documentTitle,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.documentSubtitle ?? widget.filename,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF64748B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded, size: 20),
                color: const Color(0xFF94A3B8),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),

          const SizedBox(height: 18),
          const Divider(height: 1),
          const SizedBox(height: 18),

          // Option 1: Primary Download PDF Button
          InkWell(
            onTap: _isDownloading
                ? null
                : () async {
                    setState(() => _isDownloading = true);
                    final parentContext = context;
                    Navigator.pop(context);
                    await FileDownloadService.downloadPdfAndNotify(
                      parentContext,
                      bytes: widget.bytes,
                      filename: widget.filename,
                      title: widget.documentTitle,
                    );
                  },
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF), // Blue 50
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFBFDBFE), width: 1.5),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.file_download_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'DOWNLOAD PDF FILE',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3,
                            color: Color(0xFF1E3A8A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Save directly to your Downloads folder (${widget.filename})',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF3B82F6),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: Color(0xFF2563EB),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Option 2: Print / Layout Preview
          InkWell(
            onTap: () {
              Navigator.pop(context);
              Printing.layoutPdf(
                onLayout: (PdfPageFormat format) async => widget.bytes,
                name: widget.filename,
              );
            },
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF475569),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.print_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PREVIEW & PRINT',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Open system print preview and print to printer',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: Color(0xFF94A3B8),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Option 3: Share Document
          InkWell(
            onTap: () {
              Navigator.pop(context);
              Printing.sharePdf(
                bytes: widget.bytes,
                filename: widget.filename,
              );
            },
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF16A34A), // Emerald
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.share_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'SHARE DOCUMENT',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Share via WhatsApp, Email, Drive, or other apps',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: Color(0xFF94A3B8),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
