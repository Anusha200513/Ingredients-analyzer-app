import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:mobileapp/providers/analysis_provider.dart';
import 'package:mobileapp/services/auth_service.dart';
import 'package:mobileapp/widgets/status_overlay.dart';
import 'package:mobileapp/widgets/app_drawer.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late TabController _tabController;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    
    // Load subscription data when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AnalysisProvider>(context, listen: false).loadCurrentUserSubscription();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Handle navigation arguments to set initial tab
    final arguments = ModalRoute.of(context)?.settings.arguments;
    if (arguments is int) {
      _tabController.animateTo(arguments);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source, bool isIngredientsTab) async {
    try {
      final image = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 85,
      );

      if (image != null && mounted) {
        HapticFeedback.mediumImpact();
        final provider = Provider.of<AnalysisProvider>(context, listen: false);
        
        if (isIngredientsTab) {
          provider.setIngredientsImage(File(image.path));
        } else {
          provider.setNutritionImage(File(image.path));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error picking image: ${e.toString()}'),
            action: SnackBarAction(
              label: 'Dismiss',
              onPressed: () => HapticFeedback.lightImpact(),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text('Ingredients Analyzer'),
        actions: [
          // Subscription status chip (for premium users)
          Consumer<AnalysisProvider>(
            builder: (context, provider, child) {
              final subscription = provider.currentSubscription;
              if (subscription == null || !subscription.isPremium) {
                return const SizedBox.shrink();
              }
              
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: GestureDetector(
                  onTap: () {
                    Navigator.pushNamed(context, '/subscription');
                  },
                  child: Chip(
                    label: Text(
                      provider.subscriptionDisplayText,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Colors.amber[800],
                      ),
                    ),
                    avatar: const Icon(
                            Icons.star,
                            size: 16,
                            color: Colors.amber,
                    ),
                    backgroundColor: Colors.amber[50],
                    side: const BorderSide(
                      color: Colors.amber,
                      width: 1,
                    ),
                  ),
                ),
              );
            },
          ),
          // Scan counter badge (for all users)
          Consumer<AnalysisProvider>(
            builder: (context, provider, child) {
              final subscription = provider.currentSubscription;
              if (subscription == null) {
                return const SizedBox.shrink();
              }
              
              return Padding(
                padding: const EdgeInsets.only(right: 16.0),
                child: GestureDetector(
                  onTap: () {
                    Navigator.pushNamed(context, '/subscription');
                  },
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    child: Text(
                      provider.currentScanUsage.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(60),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(25),
              border: Border.all(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
              ),
            ),
            child: TabBar(
              controller: _tabController,
              tabs: const [
                Tab(text: 'Ingredients'),
                Tab(text: 'Nutrition Facts'),
              ],
            ),
          ),
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: Consumer<AnalysisProvider>(
                  builder: (context, provider, child) {
                    return TabBarView(
                      controller: _tabController,
                      children: [
                        // Ingredients Tab
                        SingleChildScrollView(
                          child: _buildImageSelector(
                            title: 'Ingredients List',
                            subtitle: 'Take a clear photo of the ingredients list on the product packaging',
                            icon: Icons.list_alt,
                            selectedImage: provider.ingredientsImage,
                            onClear: provider.clearIngredientsImage,
                            isIngredientsTab: true,
                          ),
                        ),
                        // Nutrition Facts Tab
                        SingleChildScrollView(
                          child: _buildImageSelector(
                            title: 'Nutrition Facts',
                            subtitle: 'Optionally add the nutrition facts label for more detailed analysis',
                            icon: Icons.analytics_outlined,
                            selectedImage: provider.nutritionImage,
                            onClear: provider.clearNutritionImage,
                            isIngredientsTab: false,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              
              // Bottom Action Area
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 10,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: Consumer<AnalysisProvider>(
                  builder: (context, provider, child) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Progress Indicator
                        Row(
                          children: [
                            _buildProgressDot(
                              isActive: provider.ingredientsImage != null,
                              label: 'Ingredients',
                            ),
                            Expanded(
                              child: Container(
                                height: 2,
                                color: provider.nutritionImage != null
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context).colorScheme.outline.withOpacity(0.3),
                              ),
                            ),
                            _buildProgressDot(
                              isActive: provider.nutritionImage != null,
                              label: 'Nutrition',
                ),
              ],
            ),
                        
                        const SizedBox(height: 16),
          
                        // Clear Selection Button
                        if (provider.hasImages)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: TextButton.icon(
                              icon: const Icon(Icons.delete_sweep_outlined),
                              label: const Text("Clear All"),
                              onPressed: () {
                                HapticFeedback.lightImpact();
                                provider.clearAllImages();
                              },
                              style: TextButton.styleFrom(
                                foregroundColor: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                        
                        // Analyze Button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: provider.canAnalyze && !provider.isLoading
                                ? () {
                                    HapticFeedback.mediumImpact();
                                    
                                    // OPTIMISTIC UI: Navigate immediately to results screen
                                    Navigator.pushNamed(context, '/results');
                                    
                                    // Start analysis in background
                                    provider.analyzeProduct(context);
                                  }
                                : null,
                            icon: provider.isLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.analytics),
                            label: Text(provider.isLoading ? 'Analyzing...' : 'Analyze Product'),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
          
          // Loading/Error Overlay
          Consumer<AnalysisProvider>(
            builder: (context, provider, child) {
              return StatusOverlay(
                isLoading: provider.isLoading,
                errorMessage: provider.error,
                onRetry: provider.error != null ? () => provider.retryLastAnalysis(context) : null,
                onDismiss: provider.error != null ? provider.clearError : null,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildImageSelector({
    required String title,
    required String subtitle,
    required IconData icon,
    required File? selectedImage,
    required VoidCallback onClear,
    required bool isIngredientsTab,
  }) {
    return Container(
      margin: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              children: [
                Icon(
                  icon,
                  size: 48,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                    ),
                    textAlign: TextAlign.center,
                  ),
              ],
            ),
          ),
          
          // Image Display Area
          Container(
            height: 300,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
                width: 2,
              ),
            ),
            child: selectedImage != null
                ? Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.file(
                          selectedImage,
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.6),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.close, color: Colors.white, size: 20),
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              onClear();
                            },
                            padding: const EdgeInsets.all(8),
                            constraints: const BoxConstraints(),
                          ),
                        ),
                      ),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_a_photo_outlined,
                        size: 64,
                        color: Theme.of(context).colorScheme.outline,
                ),
                const SizedBox(height: 16),
                      Text(
                        'No image selected',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Theme.of(context).colorScheme.outline,
                        ),
                    ),
                    ],
                  ),
                ),
          
          const SizedBox(height: 24),
                
          // Action Buttons
                Row(
                  children: [
              Expanded(
                child: ElevatedButton.icon(
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                    _pickImage(ImageSource.camera, isIngredientsTab);
                      },
                      icon: const Icon(Icons.camera_alt),
                      label: const Text('Take Photo'),
                      ),
                    ),
                    const SizedBox(width: 16),
              Expanded(
                child: OutlinedButton.icon(
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                    _pickImage(ImageSource.gallery, isIngredientsTab);
                      },
                      icon: const Icon(Icons.photo_library),
                  label: const Text('Gallery'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgressDot({required bool isActive, required String label}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: isActive
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.outline.withOpacity(0.3),
            shape: BoxShape.circle,
          ),
          child: isActive
              ? const Icon(Icons.check, color: Colors.white, size: 16)
              : null,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: isActive
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.outline,
          ),
        ),
      ],
    );
  }
} 