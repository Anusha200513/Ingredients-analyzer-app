import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:fuzzy/fuzzy.dart';
import 'package:mobileapp/models/health_analysis.dart';
import 'package:mobileapp/providers/analysis_provider.dart';
import 'package:mobileapp/screens/results_screen.dart';
import 'package:mobileapp/screens/history_screen.dart';
import 'package:mobileapp/services/share_service.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'All';
  bool _isSearchExpanded = false;
  
  final List<String> _filterOptions = [
    'All',
    'Grade A',
    'Grade B', 
    'Grade C',
    'Recent (7 days)',
    'This Month',
    'Oldest First',
    'Newest First',
  ];

  @override
  void initState() {
    super.initState();
    // Load history when screen initializes to get favorites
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _isSearchExpanded 
            ? TextField(
                controller: _searchController,
                decoration: InputDecoration(
                  hintText: 'Search favorites...',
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
            : const Text('Favorites'),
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
          final favoritesWithIds = provider.favoritesWithIds;
          
          if (favoritesWithIds.isEmpty) {
            return _buildEmptyState();
          }

          // Apply search and filter
          final filteredItems = _applySearchAndFilter(favoritesWithIds);
          
          if (filteredItems.isEmpty && (_searchQuery.isNotEmpty || _selectedFilter != 'All')) {
            return _buildNoResultsState();
          }

          return Column(
            children: [
              // Filter summary bar
              if (_selectedFilter != 'All' || _searchQuery.isNotEmpty)
                _buildFilterSummary(filteredItems.length, favoritesWithIds.length),
              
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
      case 'Oldest First':
        filtered.sort((a, b) {
          final analysisA = HealthAnalysis.fromJson(a['analysis_data'] as Map<String, dynamic>);
          final analysisB = HealthAnalysis.fromJson(b['analysis_data'] as Map<String, dynamic>);
          return analysisA.savedAt.compareTo(analysisB.savedAt);
        });
        break;
      case 'Newest First':
        filtered.sort((a, b) {
          final analysisA = HealthAnalysis.fromJson(a['analysis_data'] as Map<String, dynamic>);
          final analysisB = HealthAnalysis.fromJson(b['analysis_data'] as Map<String, dynamic>);
          return analysisB.savedAt.compareTo(analysisA.savedAt);
        });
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
            Icons.favorite,
            size: 16,
            color: Theme.of(context).colorScheme.onPrimaryContainer,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Showing $filteredCount of $totalCount favorites',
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
                  ? 'No favorites match "$_searchQuery" with the current filter'
                  : 'No favorites match the current filter',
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
              Icons.favorite_border,
              size: 80,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 24),
            Text(
              'No Favorites Yet',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.7),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'You haven\'t added any analyses to your favorites yet. Add some from your scan history!',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withOpacity(0.5),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => Navigator.pushNamed(context, '/history'),
              icon: const Icon(Icons.history),
              label: const Text('View History'),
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
          const SnackBar(
            content: Text('Removed from favorites'),
            duration: Duration(seconds: 2),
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
          title: const Text('Remove from Favorites'),
          content: Text('Are you sure you want to remove "$productName" from your favorites?\n\nNote: This will not delete the analysis from your scan history.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: TextButton.styleFrom(foregroundColor: Colors.orange),
              child: const Text('Remove'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      try {
        // Use toggleFavorite instead of deleteAnalysis to only remove from favorites
        await Provider.of<AnalysisProvider>(context, listen: false)
            .toggleFavorite(databaseId, true); // true because we're removing from favorites
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Removed "$productName" from favorites'),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error removing from favorites: $e'),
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