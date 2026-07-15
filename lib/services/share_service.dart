import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import 'package:mobileapp/models/health_analysis.dart';
import 'package:mobileapp/widgets/shareable_analysis_card.dart';

class ShareService {
  static final ShareService _instance = ShareService._internal();
  factory ShareService() => _instance;
  ShareService._internal();

  static ShareService get instance => _instance;

  final ScreenshotController _screenshotController = ScreenshotController();

  /// Capture the analysis as an image and share it
  Future<void> shareAnalysisAsImage(HealthAnalysis analysis, BuildContext context) async {
    try {
      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      // Capture the widget as image
      final Uint8List? imageBytes = await _screenshotController.captureFromWidget(
        ShareableAnalysisCard(analysis: analysis),
        delay: const Duration(milliseconds: 100),
        context: context,
        pixelRatio: 3.0, // High quality image
      );

      // Hide loading indicator
      if (context.mounted) {
        Navigator.of(context).pop();
      }

      if (imageBytes == null) {
        throw Exception('Failed to capture image');
      }

      // Save to temporary file
      final tempDir = await getTemporaryDirectory();
      final fileName = 'analysis_${analysis.productIdentity.name.replaceAll(RegExp(r'[^\w\s]'), '')}_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(imageBytes);

      // Share the image
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Check out this analysis of ${analysis.productIdentity.name} from Ingredients Analyzer!',
        subject: 'Food Analysis - ${analysis.productIdentity.name}',
      );

      // Clean up temporary file after a delay
      Future.delayed(const Duration(minutes: 1), () {
        if (file.existsSync()) {
          file.deleteSync();
        }
      });

    } catch (e) {
      // Hide loading indicator if still showing
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      
      // Show error message
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to share analysis: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      
      print('Error sharing analysis: $e');
    }
  }

  /// Capture the analysis as an image and save it to gallery
  Future<void> saveAnalysisAsImage(HealthAnalysis analysis, BuildContext context) async {
    try {
      // Show loading indicator
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );

      // Capture the widget as image
      final Uint8List? imageBytes = await _screenshotController.captureFromWidget(
        ShareableAnalysisCard(analysis: analysis),
        delay: const Duration(milliseconds: 100),
        context: context,
        pixelRatio: 3.0, // High quality image
      );

      // Hide loading indicator
      if (context.mounted) {
        Navigator.of(context).pop();
      }

      if (imageBytes == null) {
        throw Exception('Failed to capture image');
      }

      // Save to downloads directory
      final downloadsDir = await getDownloadsDirectory();
      if (downloadsDir == null) {
        throw Exception('Downloads directory not available');
      }

      final fileName = 'analysis_${analysis.productIdentity.name.replaceAll(RegExp(r'[^\w\s]'), '')}_${DateTime.now().millisecondsSinceEpoch}.png';
      final file = File('${downloadsDir.path}/$fileName');
      await file.writeAsBytes(imageBytes);

      // Show success message
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Analysis saved to Downloads: $fileName'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }

    } catch (e) {
      // Hide loading indicator if still showing
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
      
      // Show error message
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save analysis: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      
      print('Error saving analysis: $e');
    }
  }

  /// Preview the shareable image before sharing
  Future<void> previewShareableImage(HealthAnalysis analysis, BuildContext context) async {
    try {
      // Capture the widget as image
      final Uint8List? imageBytes = await _screenshotController.captureFromWidget(
        ShareableAnalysisCard(analysis: analysis),
        delay: const Duration(milliseconds: 100),
        context: context,
        pixelRatio: 2.0,
      );

      if (imageBytes == null) {
        throw Exception('Failed to capture image');
      }

      // Show preview dialog
      if (context.mounted) {
        showDialog(
          context: context,
          builder: (context) => Dialog(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  child: const Text(
                    'Preview',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  constraints: const BoxConstraints(maxHeight: 500),
                  child: Image.memory(imageBytes),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Close'),
                      ),
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(context).pop();
                          shareAnalysisAsImage(analysis, context);
                        },
                        icon: const Icon(Icons.share),
                        label: const Text('Share'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }

    } catch (e) {
      // Show error message
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to preview analysis: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      
      print('Error previewing analysis: $e');
    }
  }
} 