import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:mobileapp/providers/analysis_provider.dart';
import 'package:mobileapp/widgets/status_overlay.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  final ImagePicker _picker = ImagePicker();
  List<File> _selectedImages = [];
  bool _isAnalyzing = false;

  Future<void> _pickImage(ImageSource source) async {
    try {
      final pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (pickedFile != null) {
        setState(() {
          _selectedImages.add(File(pickedFile.path));
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to pick image: ${e.toString()}'),
            action: SnackBarAction(
              label: 'Dismiss',
              onPressed: () {
                HapticFeedback.lightImpact();
              },
            ),
          ),
        );
      }
    }
  }

  Future<void> _analyzeImages() async {
    if (_selectedImages.isEmpty) return;

    setState(() {
      _isAnalyzing = true;
    });

    try {
      final provider = Provider.of<AnalysisProvider>(context, listen: false);
      
      // Set the images in the provider
      if (_selectedImages.isNotEmpty) {
        provider.setIngredientsImage(_selectedImages[0]);
      }
      if (_selectedImages.length > 1) {
        provider.setNutritionImage(_selectedImages[1]);
      }
      
      // Analyze the images
      await provider.analyzeProduct(context);

      if (mounted && provider.error == null) {
        Navigator.pushReplacementNamed(context, '/results');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Take Photos'),
      ),
      body: Stack(
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_selectedImages.isNotEmpty) ...[
                Expanded(
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _selectedImages.length,
                    itemBuilder: (context, index) {
                      return Stack(
                        children: [
                          Image.file(
                            _selectedImages[index],
                    fit: BoxFit.contain,
                          ),
                          Positioned(
                            top: 8,
                            right: 8,
                            child: IconButton(
                              icon: const Icon(Icons.close, color: Colors.white),
                              onPressed: () {
                                setState(() {
                                  _selectedImages.removeAt(index);
                                });
                              },
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton.icon(
                        onPressed: _isAnalyzing ? null : _analyzeImages,
                        icon: const Icon(Icons.check),
                        label: const Text('Analyze'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _isAnalyzing
                            ? null
                            : () {
                                setState(() {
                                  _selectedImages.clear();
                                });
                              },
                        icon: const Icon(Icons.close),
                        label: const Text('Clear All'),
                      ),
                    ],
                  ),
                ),
              ] else
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.camera_enhance,
                        size: 64,
                        color: Colors.grey,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Take photos of ingredients list and nutrition label',
                        style: TextStyle(fontSize: 16),
                      ),
                      const SizedBox(height: 32),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ElevatedButton.icon(
                            onPressed: () {
                              HapticFeedback.mediumImpact();
                              _pickImage(ImageSource.camera);
                            },
                            icon: const Icon(Icons.camera_alt),
                            label: const Text('Take Photo'),
                          ),
                          const SizedBox(width: 16),
                          OutlinedButton.icon(
                            onPressed: () {
                              HapticFeedback.mediumImpact();
                              _pickImage(ImageSource.gallery);
                            },
                            icon: const Icon(Icons.photo_library),
                            label: const Text('Choose Image'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (_isAnalyzing)
            const StatusOverlay(
              isLoading: true,
              errorMessage: null,
            ),
        ],
      ),
    );
  }
}