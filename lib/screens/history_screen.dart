import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:fuzzy/fuzzy.dart';
import 'package:mobileapp/models/health_analysis.dart';
import 'package:mobileapp/providers/analysis_provider.dart';
import 'package:mobileapp/screens/results_screen.dart';
import 'package:mobileapp/services/share_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'All';
  bool _isSearchExpanded = false;
  
  final List<String> _filterOptions = [
    'All',
    'Grade A',
    'Grade B', 
    'Grade C',
    'Favorites Only',
    'Recent (7 days)',
    'This Month',
  ];

  @override
  void initState() {
    super.initState();
    // Load history when screen initializes
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AnalysisProvider>(context, listen: false).loadHistory();
    });
    
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Color _getPurityGradeColor(int score) {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _isSearchExpanded 
            ? TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search products, brands...',
                  border: InputBorder.none,
                  hintStyle: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
                autofocus: true,
              )
            : const Text('Scan History'),
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(_isSearchExpanded ? Icons.close : Icons.search),
            onPressed: () {
    setState(() {
                _isSearchExpanded = !_isSearchExpanded;
                if (!_isSearchExpanded) {
                  _searchController.clear();
                  _searchQuery = '';
                }
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh History',
            onPressed: () {
              HapticFeedback.lightImpact();
              Provider.of<AnalysisProvider>(context, listen: false).loadHistory();
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.filter_list),
            onSelected: (value) {
        setState(() {
                _selectedFilter = value;
              });
            },
            itemBuilder: (BuildContext context) {
              return _filterOptions.map((String option) {
                return PopupMenuItem<String>(
                  value: option,
                  child: Row(
                    children: [
                      Icon(
                        _selectedFilter == option 
                            ? Icons.radio_button_checked 
                            : Icons.radio_button_unchecked,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(option),
                    ],
                  ),
                );
              }).toList();
            },
          ),
        ],
      ),
      body: Consumer<AnalysisProvider>(
        builder: (context, provider, child) {
          final historyWithIds = provider.historyWithIds;
          
          if (historyWithIds.isEmpty) {
            return _buildEmptyState();
          }

          // Apply search and filter
          final filteredItems = _applySearchAndFilter(historyWithIds);
          
          if (filteredItems.isEmpty && (_searchQuery.isNotEmpty || _selectedFilter != 'All')) {
            return _buildNoResultsState();
          }

          return Column(
            children: [
              // Filter summary bar
              if (_selectedFilter != 'All' || _searchQuery.isNotEmpty)
                _buildFilterSummary(filteredItems.length, historyWithIds.length),
              
              // Results list
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: filteredItems.length,
                  itemBuilder: (context, index) {
                    final item = filteredItems[index];
                    final analysisData = item['analysis_data'] as Map<String, dynamic>;
                    final analysis = HealthAnalysis.fromJson(analysisData);
                    final databaseId = item['id'] as int;
                    
                    return HistoryListItem(
                      analysis: analysis,
                      databaseId: databaseId,
                      onTap: () => _navigateToResults(analysis, databaseId),
                      onToggleFavorite: () => _toggleFavorite(databaseId, item['is_favorite'] as bool),
                      onDelete: () => _deleteItem(databaseId, analysis.productIdentity.name),
                      onShare: () => _shareItem(analysis),
                      searchQuery: _searchQuery, // Pass search query for highlighting
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<Map<String, dynamic>> _applySearchAndFilter(List<Map<String, dynamic>> items) {
    List<Map<String, dynamic>> filtered = items;
    
    // Apply filter first
    switch (_selectedFilter) {
      case 'Grade A':
        filtered = filtered.where((item) {
          final analysisData = item['analysis_data'] as Map<String, dynamic>;
          final analysis = HealthAnalysis.fromJson(analysisData);
          return analysis.comparativeAnalysis?.purityGrade?.toUpperCase() == 'A';
        }).toList();
        break;
      case 'Grade B':
        filtered = filtered.where((item) {
          final analysisData = item['analysis_data'] as Map<String, dynamic>;
          final analysis = HealthAnalysis.fromJson(analysisData);
          return analysis.comparativeAnalysis?.purityGrade?.toUpperCase() == 'B';
        }).toList();
        break;
      case 'Grade C':
        filtered = filtered.where((item) {
          final analysisData = item['analysis_data'] as Map<String, dynamic>;
          final analysis = HealthAnalysis.fromJson(analysisData);
          return analysis.comparativeAnalysis?.purityGrade?.toUpperCase() == 'C';
        }).toList();
        break;
      case 'Favorites Only':
        filtered = filtered.where((item) => item['is_favorite'] as bool).toList();
        break;
      case 'Recent (7 days)':
        final sevenDaysAgo = DateTime.now().subtract(const Duration(days: 7));
        filtered = filtered.where((item) {
          final analysisData = item['analysis_data'] as Map<String, dynamic>;
          final analysis = HealthAnalysis.fromJson(analysisData);
          return analysis.savedAt.isAfter(sevenDaysAgo);
        }).toList();
        break;
      case 'This Month':
        final now = DateTime.now();
        final startOfMonth = DateTime(now.year, now.month, 1);
        filtered = filtered.where((item) {
          final analysisData = item['analysis_data'] as Map<String, dynamic>;
          final analysis = HealthAnalysis.fromJson(analysisData);
          return analysis.savedAt.isAfter(startOfMonth);
        }).toList();
        break;
    }
    
    // Apply search if query is not empty
    if (_searchQuery.isNotEmpty) {
      // Convert to searchable format
      final searchableItems = filtered.map((item) {
        final analysisData = item['analysis_data'] as Map<String, dynamic>;
        final analysis = HealthAnalysis.fromJson(analysisData);
        return {
          'item': item,
          'searchText': '${analysis.productIdentity.name} ${analysis.productIdentity.brand}',
        };
      }).toList();
      
      // Create fuzzy search instance
      final fuzzy = Fuzzy(
        searchableItems,
      options: FuzzyOptions(
        keys: [
          WeightedKey(
              name: 'searchText',
              getter: (item) => (item as Map<String, dynamic>)['searchText'] as String,
              weight: 1.0,
            ),
          ],
          threshold: 0.3, // Lower threshold for more inclusive search
        ),
      );
      
      // Perform fuzzy search
      final searchResults = fuzzy.search(_searchQuery);
      filtered = searchResults.map((result) => (result.item as Map<String, dynamic>)['item'] as Map<String, dynamic>).toList();
    }
    
    return filtered;
  }

  Widget _buildFilterSummary(int filteredCount, int totalCount) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outline.withOpacity(0.2),
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.info_outline,
            size: 16,
            color: Theme.of(context).colorScheme.onPrimaryContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Showing $filteredCount of $totalCount results',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ),
          ),
          if (_selectedFilter != 'All') ...[
            Chip(
              label: Text(
                _selectedFilter,
                style: const TextStyle(fontSize: 12),
              ),
              backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
              deleteIcon: const Icon(Icons.close, size: 16),
              onDeleted: () {
                setState(() {
                  _selectedFilter = 'All';
                });
              },
            ),
          ],
          if (_searchQuery.isNotEmpty) ...[
            const SizedBox(width: 8),
            Chip(
              label: Text(
                '"$_searchQuery"',
                style: const TextStyle(fontSize: 12),
              ),
              backgroundColor: Theme.of(context).colorScheme.secondaryContainer,
              deleteIcon: const Icon(Icons.close, size: 16),
              onDeleted: () {
                setState(() {
                  _searchController.clear();
                  _searchQuery = '';
                });
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNoResultsState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: 80,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 24),
            Text(
              'No Results Found',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _searchQuery.isNotEmpty
                  ? 'No products match "$_searchQuery" with the current filter'
                  : 'No products match the current filter',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_searchQuery.isNotEmpty)
                  OutlinedButton(
                    onPressed: () {
                      setState(() {
                        _searchController.clear();
                        _searchQuery = '';
                      });
                    },
                    child: const Text('Clear Search'),
                  ),
                if (_searchQuery.isNotEmpty && _selectedFilter != 'All')
                  const SizedBox(width: 12),
                if (_selectedFilter != 'All')
                  OutlinedButton(
                    onPressed: () {
    setState(() {
                        _selectedFilter = 'All';
                      });
                    },
                    child: const Text('Clear Filter'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.history,
              size: 80,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 24),
            Text(
              'No Scan History',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Your scan history will appear here',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => Navigator.pushNamed(context, '/'),
              icon: const Icon(Icons.camera_alt),
              label: const Text('Start Scanning'),
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToResults(HealthAnalysis analysis, int databaseId) {
    HapticFeedback.lightImpact();
    
    // Load the analysis into the provider with its database ID
    Provider.of<AnalysisProvider>(context, listen: false)
        .loadAnalysisFromHistory(databaseId, analysis);
    
    // Navigate to results screen
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ResultsScreen(),
      ),
    );
  }

  Future<void> _toggleFavorite(int databaseId, bool currentStatus) async {
    try {
      await Provider.of<AnalysisProvider>(context, listen: false)
          .toggleFavorite(databaseId, currentStatus);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              currentStatus ? 'Removed from favorites' : 'Added to favorites'
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error updating favorite: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _deleteItem(int databaseId, String productName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Analysis'),
          content: Text('Are you sure you want to delete "$productName"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      try {
        await Provider.of<AnalysisProvider>(context, listen: false)
            .deleteAnalysis(databaseId);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Deleted "$productName"'),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error deleting analysis: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _shareItem(HealthAnalysis analysis) async {
    await ShareService.instance.shareAnalysisAsImage(analysis, context);
  }
}

class HistoryListItem extends StatelessWidget {
  final HealthAnalysis analysis;
  final int databaseId;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;
  final VoidCallback onDelete;
  final VoidCallback? onShare;
  final String? searchQuery;

  const HistoryListItem({
    super.key,
    required this.analysis,
    required this.databaseId,
    required this.onTap,
    required this.onToggleFavorite,
    required this.onDelete,
    this.onShare,
    this.searchQuery,
  });

  Color _getPurityGradeColor(int score) {
    if (score >= 80) return Colors.green;
    if (score >= 60) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    final dateFormatter = DateFormat('MMM dd, yyyy • HH:mm');
    final purityScore = analysis.comparativeAnalysis?.purityScore ?? 0;
    final purityGrade = analysis.comparativeAnalysis?.purityGrade ?? 'N/A';
    
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Slidable(
        key: ValueKey(databaseId),
      startActionPane: ActionPane(
          motion: const ScrollMotion(),
        children: [
          SlidableAction(
              onPressed: (_) => onToggleFavorite(),
              backgroundColor: analysis.isFavorite ? Colors.grey : Colors.red,
            foregroundColor: Colors.white,
              icon: analysis.isFavorite ? Icons.favorite_border : Icons.favorite,
            label: analysis.isFavorite ? 'Unfavorite' : 'Favorite',
            ),
            if (onShare != null)
              SlidableAction(
                onPressed: (_) => onShare!(),
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white,
                icon: Icons.share,
                label: 'Share',
          ),
        ],
      ),
      endActionPane: ActionPane(
          motion: const ScrollMotion(),
        children: [
          SlidableAction(
              onPressed: (_) => onDelete(),
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
              icon: Icons.delete,
            label: 'Delete',
          ),
        ],
      ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Purity Score Ring
                _buildPurityRing(purityScore, purityGrade),
                const SizedBox(width: 16),
                
                // Product Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHighlightedText(
                        analysis.productIdentity.name,
                        searchQuery,
                        Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 2,
                      ),
                      const SizedBox(height: 4),
                      _buildHighlightedText(
                        analysis.productIdentity.brand,
                        searchQuery,
                        Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                              dateFormatter.format(analysis.savedAt),
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHighlightedText(String text, String? query, TextStyle? style, {int? maxLines}) {
    if (query == null || query.isEmpty) {
      return Text(
        text,
        style: style,
        maxLines: maxLines,
        overflow: maxLines != null ? TextOverflow.ellipsis : null,
      );
    }

    final lowerText = text.toLowerCase();
    final lowerQuery = query.toLowerCase();
    final index = lowerText.indexOf(lowerQuery);

    if (index == -1) {
      return Text(
        text,
        style: style,
        maxLines: maxLines,
        overflow: maxLines != null ? TextOverflow.ellipsis : null,
      );
    }

    return RichText(
      maxLines: maxLines,
      overflow: maxLines != null ? TextOverflow.ellipsis : TextOverflow.visible,
      text: TextSpan(
          children: [
          if (index > 0)
            TextSpan(
              text: text.substring(0, index),
              style: style,
            ),
          TextSpan(
            text: text.substring(index, index + query.length),
            style: style?.copyWith(
              backgroundColor: Colors.yellow.withOpacity(0.3),
              fontWeight: FontWeight.bold,
            ),
          ),
          if (index + query.length < text.length)
            TextSpan(
              text: text.substring(index + query.length),
              style: style,
            ),
        ],
      ),
    );
  }

  Widget _buildPurityRing(int score, String grade) {
    final color = _getPurityGradeColor(score);
    final progress = score > 0 ? score / 100.0 : 0.1; // Ensure minimum visibility
    
    return SizedBox(
      width: 60,
      height: 60,
      child: Stack(
        children: [
          // Background Circle
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.3), // Increased opacity for visibility
            ),
          ),
          
          // Progress Ring
          SizedBox(
            width: 60,
            height: 60,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 4,
              backgroundColor: Colors.grey.withOpacity(0.3),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          
          // Score Text
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  score.toString(),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                Text(
                  grade,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: color,
                  ),
                ),
              ],
                      ),
                    ),
                  ],
                ),
    );
  }
} 