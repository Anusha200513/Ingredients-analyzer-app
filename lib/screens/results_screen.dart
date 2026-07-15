
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:mobileapp/models/health_analysis.dart';
import 'package:mobileapp/providers/analysis_provider.dart';
import 'package:mobileapp/services/share_service.dart';
import 'package:mobileapp/widgets/status_overlay.dart';

class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> with TickerProviderStateMixin {
  late TabController _tabController;
  late AnimationController _ringAnimationController;
  late AnimationController _scoreAnimationController;
  late Animation<double> _ringAnimation;
  late Animation<double> _scoreScaleAnimation;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    
    // Ring animation setup
    _ringAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _ringAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _ringAnimationController,
      curve: Curves.easeOutCubic,
    ));

    // Score animation setup
    _scoreAnimationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _scoreScaleAnimation = Tween<double>(
      begin: 0.5,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _scoreAnimationController,
      curve: Curves.elasticOut,
    ));

    // Check if we have immediate data (from history) to start animations right away
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final analysisProvider = Provider.of<AnalysisProvider>(context, listen: false);
      final routeArgs = ModalRoute.of(context)?.settings.arguments as HealthAnalysis?;
      
      if (routeArgs != null || analysisProvider.lastAnalysis != null) {
        // Data is immediately available, start animations
        _startAnimations();
      } else {
        // Listen for data from API
        _listenForApiData();
      }
    });
  }

  void _listenForApiData() {
    final analysisProvider = Provider.of<AnalysisProvider>(context, listen: false);
    
    // Add listener for when analysis completes
    void listener() {
      if (analysisProvider.lastAnalysis != null && !analysisProvider.isLoading) {
        _startAnimations();
        // Remove listener after first successful load
        analysisProvider.removeListener(listener);
      }
    }
    
    analysisProvider.addListener(listener);
  }

  void _startAnimations() {
    _ringAnimationController.forward().then((_) {
      if (mounted) {
        _scoreAnimationController.forward();
      }
    });
  }

  void _restartAnimations() {
    _ringAnimationController.reset();
    _scoreAnimationController.reset();
    _startAnimations();
  }



  @override
  void dispose() {
    _tabController.dispose();
    _ringAnimationController.dispose();
    _scoreAnimationController.dispose();
    super.dispose();
  }

  Color _getHealthRingColor(int score) {
    if (score >= 85) return Colors.green;
    if (score >= 65) return Colors.orange;
    return Colors.red;
  }

  Widget _buildAnimatedTabContent(Widget child) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (Widget child, Animation<double> animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.0, 0.05),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: KeyedSubtree(
        key: ValueKey<int>(_tabController.index),
        child: child,
      ),
    );
  }

  Widget _buildHealthRing(HealthAnalysis analysis) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Dual rings row
          Row(
            children: [
              // Left Ring: Overall Health
              Expanded(
                child: _buildOverallHealthRing(analysis),
              ),
              const SizedBox(width: 16),
              // Right Ring: Label Purity
              Expanded(
                child: _buildLabelPurityRing(analysis),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Product summary below both rings
          Text(
            analysis.overallAssessment.oneLineSummary,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Processing Level: ${analysis.overallAssessment.processingScore}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.secondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverallHealthRing(HealthAnalysis analysis) {
    final score = analysis.overallAssessment.overallScore;
    final color = _getHealthRingColor(score);

    return Column(
      children: [
        // Title
        Text(
          'Overall Health',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        // Ring
        SizedBox(
          height: 150,
          width: 150,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Background ring
              SizedBox(
                height: 130,
                width: 130,
                child: CircularProgressIndicator(
                  value: 1,
                  strokeWidth: 12,
                  color: Colors.grey.withOpacity(0.2),
                ),
              ),
              // Animated score ring
              SizedBox(
                height: 130,
                width: 130,
                child: AnimatedBuilder(
                  animation: _ringAnimation,
                  builder: (context, child) {
                    return CircularProgressIndicator(
                      value: _ringAnimation.value * (score / 100),
                      strokeWidth: 12,
                      color: color,
                    );
                  },
                ),
              ),
              // Score display
              ScaleTransition(
      scale: _scoreScaleAnimation,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
                      score.toString(),
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            analysis.overallAssessment.letterGrade,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(
            width: 100, // Constrain width to prevent overflow
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
            analysis.overallAssessment.category,
                      style: Theme.of(context).textTheme.bodySmall,
                      textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLabelPurityRing(HealthAnalysis analysis) {
    final comparativeAnalysis = analysis.comparativeAnalysis;
    
    // Fallback values if comparative analysis is not available
    final purityScore = comparativeAnalysis?.purityScore ?? 0;
    final purityGrade = comparativeAnalysis?.purityGrade ?? 'N/A';
    final puritySummary = comparativeAnalysis?.puritySummary ?? 'Purity analysis not available';
    
    final color = _getPurityRingColor(purityScore);

    return Column(
      children: [
        // Title
        Text(
          'Label Purity',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        // Tappable Ring
        GestureDetector(
          onTap: () => _showPurityDetails(puritySummary),
          child: SizedBox(
            height: 150,
            width: 150,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Background ring
                SizedBox(
                  height: 130,
                  width: 130,
                  child: CircularProgressIndicator(
                    value: 1,
                    strokeWidth: 12,
                    color: Colors.grey.withOpacity(0.2),
                  ),
                ),
                // Animated purity ring
                SizedBox(
                  height: 130,
                  width: 130,
                  child: AnimatedBuilder(
                    animation: _ringAnimation,
                    builder: (context, child) {
                      return CircularProgressIndicator(
                        value: _ringAnimation.value * (purityScore / 100),
                        strokeWidth: 12,
                        color: color,
                      );
                    },
                  ),
                ),
                // Purity score display
                ScaleTransition(
                  scale: _scoreScaleAnimation,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        purityScore.toString(),
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                      SizedBox(
                        width: 80, // Constrain width for grade
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                        purityGrade,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                        ),
                      ),
                      SizedBox(
                        width: 100, // Constrain width for label
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                        'Clean Label',
                        style: Theme.of(context).textTheme.bodySmall,
                        textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Tap indicator
                Positioned(
                  bottom: 10,
                  child: Icon(
                    Icons.info_outline,
                    size: 16,
                    color: color.withOpacity(0.7),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Color _getPurityRingColor(int score) {
    // Use the same dynamic color system as health ring
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.orange;
    return Colors.red;
  }

  void _showPurityDetails(String puritySummary) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        margin: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.verified,
                    color: const Color(0xFF26A69A),
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Label Purity Analysis',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
          ),
          const SizedBox(height: 16),
          Text(
                puritySummary,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Got it'),
            ),
          ),
        ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabs() {
    return TabBar(
      controller: _tabController,
      labelColor: Theme.of(context).colorScheme.primary,
      unselectedLabelColor: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
      indicator: UnderlineTabIndicator(
        borderSide: BorderSide(
          width: 3.0,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
      tabs: const [
        Tab(text: 'Summary'),
        Tab(text: 'Ingredients'),
        Tab(text: 'Nutrition'),
        Tab(text: 'Advice'),
      ],
    );
  }

  Widget _buildTabContent(HealthAnalysis analysis) {
    return TabBarView(
      controller: _tabController,
      children: [
        RepaintBoundary(
          child: _buildAnimatedTabContent(_buildSummaryTab(analysis)),
        ),
        RepaintBoundary(
          child: _buildAnimatedTabContent(_buildIngredientsTab(analysis)),
        ),
        RepaintBoundary(
          child: _buildAnimatedTabContent(_buildNutritionTab(analysis)),
        ),
        RepaintBoundary(
          child: _buildAnimatedTabContent(_buildAdviceTab(analysis)),
        ),
      ],
    );
  }

  Widget _buildSummaryTab(HealthAnalysis analysis) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Allergen Alert Card (if present)
          if (analysis.allergenAlert != null)
            _buildAllergenCard(analysis.allergenAlert!.allergenStatement),
          
          // Health Benefits Card
          if (analysis.healthContext?.potentialHealthBenefits.isNotEmpty ?? false)
            _buildHealthBenefitsCard(analysis.healthContext!.potentialHealthBenefits),
          
          // Health Risks Card
          if (analysis.healthContext?.potentialHealthRisks.isNotEmpty ?? false)
            _buildHealthRisksCard(analysis.healthContext!.potentialHealthRisks),
          
          // Original content
          _buildSection('Pros', analysis.detailedAnalysis.pros),
          const SizedBox(height: 16),
          _buildSection('Cons', analysis.detailedAnalysis.cons),
          const SizedBox(height: 16),
          _buildRedFlagsSection(analysis.detailedAnalysis.redFlags),
        ],
      ),
    );
  }

  Widget _buildAllergenCard(String allergenAlert) {
    return _buildGlassmorphicCard(
      backgroundColor: Colors.orange,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.orange.shade700,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  'Allergen Information',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.orange.shade700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              allergenAlert,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHealthBenefitsCard(List<String> benefits) {
    return _buildGlassmorphicCard(
      backgroundColor: Colors.green,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.favorite,
                  color: Colors.green.shade700,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  'Potential Health Benefits',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...benefits.map((benefit) => Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.check_circle,
                    color: Colors.green.shade600,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      benefit,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildHealthRisksCard(List<String> risks) {
    return _buildGlassmorphicCard(
      backgroundColor: Colors.red,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.warning,
                  color: Colors.red.shade700,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  'Potential Health Risks',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.red.shade700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...risks.map((risk) => Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.error,
                    color: Colors.red.shade600,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      risk,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildIngredientsTab(HealthAnalysis analysis) {
    // Check if ingredients were found (simplified check)
    if (analysis.ingredientsAnalysis.isEmpty) {
      return _buildMissingDataPlaceholder(
        icon: Icons.menu_book_outlined,
        title: 'No ingredients list found.',
        subtitle: 'Provide an ingredients image for a complete analysis.',
        buttonText: 'Add Ingredients Image',
        onButtonPressed: () {
          Navigator.of(context).popAndPushNamed('/', arguments: 0);
        },
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: analysis.ingredientsAnalysis.length,
      itemBuilder: (context, index) {
        final ingredient = analysis.ingredientsAnalysis[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 8.0),
          child: ExpansionTile(
            leading: _buildImpactIndicator(ingredient.impact),
            title: Text(
              ingredient.name,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text(
                  ingredient.oneLineDescription,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${ingredient.category} • Score: ${ingredient.score}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
              ],
            ),
            trailing: CircleAvatar(
              backgroundColor: _getHealthRingColor(ingredient.score),
              child: Text(
                ingredient.score.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ),
            onExpansionChanged: (expanded) {
              HapticFeedback.selectionClick();
            },
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16.0, 0.0, 16.0, 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Divider(),
                    const SizedBox(height: 8),
                    Text(
                      'Detailed Analysis',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      ingredient.reason,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildImpactIndicator(String impact) {
    final Color color;
    final IconData icon;

    switch (impact.toLowerCase()) {
      case 'positive':
        color = Colors.green;
        icon = Icons.add_circle;
      case 'negative':
        color = Colors.red;
        icon = Icons.remove_circle;
      default: // neutral
        color = Colors.orange;
        icon = Icons.radio_button_checked;
    }

    return Icon(
      icon,
      color: color,
      size: 24,
    );
  }

  Widget _buildMissingDataPlaceholder({
    required IconData icon,
    required String title,
    required String subtitle,
    required String buttonText,
    required VoidCallback onButtonPressed,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 50,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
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
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: onButtonPressed,
              child: Text(buttonText),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNutritionTab(HealthAnalysis analysis) {
    // Check if nutrition facts were found using detectionStatus
    if (analysis.detectionStatus == null || !analysis.detectionStatus!.nutritionFactsFound) {
      return _buildMissingDataPlaceholder(
        icon: Icons.bar_chart_outlined,
        title: 'No nutrition facts provided for analysis',
        subtitle: 'Provide a nutrition facts image for a complete analysis.',
        buttonText: 'Add Nutrition Facts Image',
        onButtonPressed: () {
          Navigator.of(context).popAndPushNamed('/', arguments: 1);
        },
      );
    }

    return Consumer<AnalysisProvider>(
      builder: (context, provider, child) {
        final currentBasis = provider.currentNutritionBasis;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
      children: [
              // Header Card with Toggle
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      // Title and Basis
                      Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Nutrition Facts',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              currentBasis,
            style: Theme.of(context).textTheme.titleMedium,
                              textAlign: TextAlign.end,
                            ),
          ),
                ],
          ),
          
          const SizedBox(height: 16),
          
                      // Toggle Control
                      _buildNutritionToggle(provider, analysis),
                      
                      // Confidence and Reasoning Display
                      if (analysis.nutritionFacts.reasoning != null)
                        _buildReasoningInfo(analysis.nutritionFacts.reasoning!),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 16),
          
              // Enhanced Nutrition Display
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
                      // Header
                  Text(
                        'Nutrition Information',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                      _buildHierarchicalNutritionDisplay(provider.getCurrentNutrients()),
                ],
              ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNutritionToggle(AnalysisProvider provider, HealthAnalysis analysis) {
    final nutritionFacts = analysis.nutritionFacts;
    final hasPerServing = nutritionFacts.nutrientsPerServing.isNotEmpty || 
                         (nutritionFacts.servingSize != null && 
                          nutritionFacts.servingSize!.isNotEmpty && 
                          nutritionFacts.servingSize != 'N/A');
    final hasPer100g = nutritionFacts.nutrientsPer100g.isNotEmpty || nutritionFacts.nutrients.isNotEmpty;
    
    // Only show toggle if we have both types of data
    if (!hasPerServing || !hasPer100g) {
      return const SizedBox.shrink();
    }
    
    return SizedBox(
      width: double.infinity,
      child: CupertinoSlidingSegmentedControl<NutritionViewMode>(
        groupValue: provider.nutritionViewMode,
        onValueChanged: (NutritionViewMode? value) {
          if (value != null) {
            HapticFeedback.selectionClick();
            provider.toggleNutritionViewMode(value);
          }
        },
        children: const {
          NutritionViewMode.perServing: Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Text('Per Serving'),
          ),
          NutritionViewMode.per100g: Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Text('Per 100g'),
          ),
        },
      ),
    );
  }

  Widget _buildReasoningInfo(NutritionReasoning reasoning) {
    if (reasoning.overallConfidence < 0.8 || reasoning.validationWarnings.isNotEmpty) {
      return Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: reasoning.overallConfidence < 0.7 ? Colors.red[50] : Colors.orange[50],
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: reasoning.overallConfidence < 0.7 ? Colors.red[200]! : Colors.orange[200]!,
          ),
        ),
        child: Row(
          children: [
            Icon(
              reasoning.overallConfidence < 0.7 ? Icons.warning : Icons.info,
              color: reasoning.overallConfidence < 0.7 ? Colors.red[700] : Colors.orange[700],
              size: 20,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                reasoning.validationWarnings.isNotEmpty 
                  ? 'Data validation warnings detected'
                  : 'Low confidence in extracted values (${(reasoning.overallConfidence * 100).toStringAsFixed(0)}%)',
                style: TextStyle(
                  color: reasoning.overallConfidence < 0.7 ? Colors.red[700] : Colors.orange[700],
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildHierarchicalNutritionDisplay(List<Nutrient> nutrients) {
    if (nutrients.isEmpty) {
      return const Text('No nutrition data available');
    }

    // Build hierarchical structure by processing nutrients in order
        final List<Widget> nutritionWidgets = [];
        
        for (int i = 0; i < nutrients.length; i++) {
          final nutrient = nutrients[i];
          
          // Find children for this nutrient (next nutrients with higher depth)
          final List<Nutrient> children = [];
          for (int j = i + 1; j < nutrients.length; j++) {
            final nextNutrient = nutrients[j];
            if (nextNutrient.depth > nutrient.depth) {
              // This is a child of the current nutrient
              children.add(nextNutrient);
            } else {
              // We've reached a sibling or parent, stop looking for children
              break;
            }
          }
          
          // Only render if this is a top-level nutrient (depth 0) 
          // or if it hasn't been rendered as a child yet
          if (nutrient.depth == 0) {
            nutritionWidgets.add(
              _buildNutrientWithChildren(nutrient, children, i, nutrients)
            );
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: nutritionWidgets,
        );
  }

  Widget _buildNutrientWithChildren(
    Nutrient nutrient, 
    List<Nutrient> children, 
    int index, 
    List<Nutrient> allNutrients
  ) {
    final hasChildren = children.isNotEmpty;
    
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4.0),
      decoration: BoxDecoration(
        color: hasChildren ? Theme.of(context).colorScheme.surface.withOpacity(0.1) : null,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ExpansionTile(
        leading: _buildConfidenceIndicator(nutrient.confidence),
        title: Text(
          nutrient.nutrient,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              nutrient.amount,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
            if (hasChildren) const SizedBox(width: 8),
            if (hasChildren) const Icon(Icons.expand_more, size: 16),
          ],
        ),
        children: children.map((child) {
          final childIndex = allNutrients.indexOf(child);
          return _buildChildNutrient(child, childIndex, allNutrients);
        }).toList(),
        initiallyExpanded: hasChildren, // Auto-expand if has children
      ),
    );
  }

  Widget _buildChildNutrient(
    Nutrient nutrient, 
    int index, 
    List<Nutrient> allNutrients
  ) {
    return Container(
      margin: EdgeInsets.only(
        left: 16.0 * nutrient.depth,
        top: 2.0,
        bottom: 2.0,
      ),
      child: Row(
            children: [
          // Visual connector for hierarchy
          Container(
            width: 12,
            height: 12,
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              border: Border.all(
                color: Theme.of(context).colorScheme.outline.withOpacity(0.3),
                width: 1,
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(6),
              ),
            ),
          ),
          _buildConfidenceIndicator(nutrient.confidence),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              nutrient.nutrient,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.8),
              ),
            ),
          ),
          Text(
            nutrient.amount,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
    );
  }







  Widget _buildConfidenceIndicator(double confidence) {
    Color color;
    IconData icon;
    String tooltip;

    if (confidence >= 0.9) {
      color = Colors.green;
      icon = Icons.check_circle;
      tooltip = 'High confidence (${(confidence * 100).toStringAsFixed(0)}%)';
    } else if (confidence >= 0.7) {
      color = Colors.orange;
      icon = Icons.warning;
      tooltip = 'Medium confidence (${(confidence * 100).toStringAsFixed(0)}%)';
    } else {
      color = Colors.red;
      icon = Icons.error;
      tooltip = 'Low confidence (${(confidence * 100).toStringAsFixed(0)}%)';
    }

    return Tooltip(
      message: tooltip,
      child: Icon(
        icon,
        color: color,
        size: 16,
      ),
    );
  }

  Widget _buildAdviceTab(HealthAnalysis analysis) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildAdviceSection(
            'Consumption Guide',
            [
              analysis.consumptionGuide.recommendedFrequency,
              analysis.consumptionGuide.portionGuidance,
              analysis.consumptionGuide.targetAudience,
            ],
          ),
          const SizedBox(height: 24),
          _buildHealthierAlternatives(analysis.healthierAlternatives),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<String> items) {
    return _buildGlassmorphicCard(
      backgroundColor: title == 'Pros' ? Colors.green : Colors.orange,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
        ),
            ),
            const SizedBox(height: 12),
        ...items.map((item) => Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
                  Icon(
                    title == 'Pros' ? Icons.check_circle : Icons.warning,
                    size: 16,
                    color: title == 'Pros' ? Colors.green : Colors.orange,
                  ),
                  const SizedBox(width: 8),
              Expanded(child: Text(item)),
            ],
          ),
        )),
      ],
        ),
      ),
    );
  }

  Widget _buildRedFlagsSection(List<String> redFlags) {
    if (redFlags.isEmpty) return const SizedBox.shrink();
    
    return _buildGlassmorphicCard(
      backgroundColor: Colors.red,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
            Row(
              children: [
                Icon(
                  Icons.flag_rounded,
                  color: Colors.red.shade700,
                  size: 24,
                ),
                const SizedBox(width: 8),
        Text(
          'Red Flags',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                        color: Colors.red.shade700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...redFlags.map((flag) => Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                      Icon(
                        Icons.error_outline,
                        color: Colors.red.shade600,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          flag, // Display the string directly
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                  ),
              ],
          ),
        )),
      ],
        ),
      ),
    );
  }

  Widget _buildAdviceSection(String title, List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        ...items.map((item) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.0),
          child: Text(item),
        )),
      ],
    );
  }

  Widget _buildHealthierAlternatives(List<String> alternatives) {
    if (alternatives.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Healthier Alternatives',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        ...alternatives.map((alternative) => Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            '• $alternative',
            style: const TextStyle(fontSize: 16),
          ),
        )).toList(),
      ],
    );
  }

  // Glassmorphism wrapper for modern card effects
  Widget _buildGlassmorphicCard({
    required Widget child,
    EdgeInsetsGeometry? margin,
    Color? backgroundColor,
  }) {
    return Container(
      margin: margin ?? const EdgeInsets.only(bottom: 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              color: backgroundColor?.withOpacity(0.1) ?? 
                     Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withOpacity(0.2),
                width: 1.5,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }

  Widget _buildSkeletonTabContent() {
    return TabBarView(
      controller: _tabController,
      children: [
        _buildSkeletonSummaryTab(),
        _buildSkeletonIngredientsTab(),
        _buildSkeletonNutritionTab(),
        _buildSkeletonAdviceTab(),
      ],
    );
  }

  Widget _buildSkeletonSummaryTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          const SkeletonCard(
            lineWidths: [0.9, 0.7, 0.8, 0.6],
          ),
          const SkeletonCard(
            lineWidths: [0.8, 0.9, 0.5],
          ),
          const SkeletonCard(
            lineWidths: [0.7, 0.8, 0.9, 0.6, 0.4],
          ),
        ],
        ),
      );
    }

  Widget _buildSkeletonIngredientsTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: List.generate(
          6,
          (index) => const SkeletonListTile(),
        ),
      ),
    );
  }

  Widget _buildSkeletonNutritionTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          const SkeletonCard(
            lineWidths: [0.6, 0.8, 0.7],
          ),
          Card(
            margin: const EdgeInsets.only(bottom: 16),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonLoader(
                    width: MediaQuery.of(context).size.width * 0.5,
                    height: 20,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 16),
                  // Skeleton table rows
                  ...List.generate(8, (index) => Padding(
                    padding: const EdgeInsets.only(bottom: 8.0),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: SkeletonLoader(
                            width: double.infinity,
                            height: 16,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 1,
                          child: SkeletonLoader(
                            width: double.infinity,
                            height: 16,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 1,
                          child: SkeletonLoader(
                            width: double.infinity,
                            height: 16,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ],
                    ),
                  )),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkeletonAdviceTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          const SkeletonCard(
            lineWidths: [0.8, 0.9, 0.7, 0.6],
          ),
          const SkeletonCard(
            lineWidths: [0.6, 0.8, 0.9],
          ),
          const SkeletonCard(
            lineWidths: [0.9, 0.5, 0.7, 0.8],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // First, check if we have data from route arguments (from history)
    final routeArgs = ModalRoute.of(context)?.settings.arguments as HealthAnalysis?;
    
    return Consumer<AnalysisProvider>(
      builder: (context, analysisProvider, child) {
        // Use route arguments if available (from history), otherwise use provider data
        final healthAnalysis = routeArgs ?? analysisProvider.lastAnalysis;
        final isLoading = routeArgs == null ? analysisProvider.isLoading : false;
        final hasError = routeArgs == null ? (analysisProvider.error != null) : false;
        final isFromHistory = routeArgs != null;

        // Ensure animations are started when we have analysis data
        if (healthAnalysis != null && !_ringAnimationController.isAnimating && !_ringAnimationController.isCompleted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              _startAnimations();
            }
          });
        }

        // Check save status every time the screen builds
        if (healthAnalysis != null) {
          Provider.of<AnalysisProvider>(context, listen: false).checkSaveStatus(healthAnalysis);
        }

    return Scaffold(
      appBar: AppBar(
            title: Text(healthAnalysis?.productIdentity.name ?? 'Analyzing Product...'),
        elevation: 0,
                    actions: [
          // Dynamic Save Button with Consumer
          if (healthAnalysis != null && !isFromHistory)
            Consumer<AnalysisProvider>(
              builder: (context, provider, child) {
                // Check the state from the provider
                if (provider.isCurrentAnalysisSaved) {
                  // If already saved, show a filled icon
                  return IconButton(
                    icon: const Icon(Icons.bookmark_added), // Filled icon
                    tooltip: 'Already saved in History',
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      // Inform the user it's already saved
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('This analysis is already saved in your history.')),
                      );
                    },
                  );
                } else {
                  // If not saved, show the border icon to allow saving
                  return IconButton(
                    icon: const Icon(Icons.bookmark_border_outlined), // Border icon
                    tooltip: 'Save to History',
                    onPressed: () async {
                      HapticFeedback.mediumImpact();
                      // Call your existing save method
                      final success = await provider.saveCurrentAnalysis();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              success 
                                ? 'Analysis saved to history!' 
                                : 'Failed to save analysis'
                            ),
                            backgroundColor: success ? Colors.green : Colors.red,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                        // Update save status after successful save
                        if (success) {
                          provider.checkSaveStatus(healthAnalysis);
                        }
                      }
                    },
                  );
                }
              },
            ),
          if (healthAnalysis != null)
            PopupMenuButton<String>(
              icon: const Icon(Icons.share),
              tooltip: 'Share Analysis',
              itemBuilder: (BuildContext context) => [
                const PopupMenuItem<String>(
                  value: 'share_image',
                  child: ListTile(
                    leading: Icon(Icons.image),
                    title: Text('Share as Image'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'preview_image',
                  child: ListTile(
                    leading: Icon(Icons.preview),
                    title: Text('Preview Image'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'save_image',
                  child: ListTile(
                    leading: Icon(Icons.download),
                    title: Text('Save Image'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
              onSelected: (String value) async {
                HapticFeedback.lightImpact();
                switch (value) {
                  case 'share_image':
                    await ShareService.instance.shareAnalysisAsImage(healthAnalysis, context);
                    break;
                  case 'preview_image':
                    await ShareService.instance.previewShareableImage(healthAnalysis, context);
                    break;
                  case 'save_image':
                    await ShareService.instance.saveAnalysisAsImage(healthAnalysis, context);
                    break;
                }
              },
            ),
          if (isLoading)
            const Padding(
              padding: EdgeInsets.all(16.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
        ],
          ),
          body: healthAnalysis != null
              ? _buildAnalysisContent(healthAnalysis)
              : _buildLoadingContent(isLoading, hasError, analysisProvider),
        );
      },
    );
  }

  Widget _buildAnalysisContent(HealthAnalysis healthAnalysis) {
    return Column(
        children: [
        // Health Ring
          _buildHealthRing(healthAnalysis),
        
        // Tabs
          _buildTabs(),
        
        // Tab Content
          Expanded(
            child: _buildTabContent(healthAnalysis),
          ),
        ],
    );
  }

  Widget _buildLoadingContent(bool isLoading, bool hasError, AnalysisProvider analysisProvider) {
    return Stack(
      children: [
        Column(
          children: [
            // Skeleton Health Ring
            const SkeletonHealthRing(),
            
            // Tabs
            _buildTabs(),
            
            // Skeleton Tab Content
            Expanded(
              child: _buildSkeletonTabContent(),
            ),
          ],
        ),
        
        // Error overlay (only show if there's an error)
        if (hasError)
          StatusOverlay(
            isLoading: false,
            errorMessage: analysisProvider.error,
            onRetry: () {
              analysisProvider.retryLastAnalysis(context);
            },
            onDismiss: () {
              Navigator.pop(context);
            },
          ),
      ],
    );
  }
}