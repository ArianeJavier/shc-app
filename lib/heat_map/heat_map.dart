import 'package:flutter/material.dart';
import 'package:shc/home_page/home_page.dart';
import 'package:shc/heat_map/map.dart';

class HeatMap extends StatefulWidget {
  const HeatMap({super.key});

  @override
  State<HeatMap> createState() => _HeatMapState();
}

class _HeatMapState extends State<HeatMap> {
  final GlobalKey<HeatMapScreenState> _mapKey = GlobalKey<HeatMapScreenState>();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final LayerLink _layerLink = LayerLink();
  String query = "";
  List<Map<String, dynamic>> _searchResults = [];
  OverlayEntry? _overlayEntry;

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(() {
      if (!_searchFocusNode.hasFocus) {
        _removeOverlay();
      }
    });
  }

  @override
  void dispose() {
    _removeOverlay();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _searchLocations(String query) {
    if (query.isEmpty) {
      setState(() {
        _searchResults = [];
      });
      _removeOverlay();
      return;
    }

    final lowerQuery = query.toLowerCase();
    final mapState = _mapKey.currentState;
    
    if (mapState == null) {
      setState(() {
        _searchResults = [];
      });
      return;
    }

    final allAreas = [...mapState.barangays, ...mapState.municipalities];
    
    final results = allAreas.where((area) {
      final name = (area["name"] as String).toLowerCase();
      return name.contains(lowerQuery);
    }).toList();

    setState(() {
      _searchResults = results;
    });

    if (results.isNotEmpty) {
      _showOverlay();
    } else {
      _removeOverlay();
    }
  }

  void _showOverlay() {
    _removeOverlay();

    final overlay = Overlay.of(context);
    final renderBox = context.findRenderObject() as RenderBox?;
    
    if (renderBox == null) return;

    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        width: renderBox.size.width * 0.25, // Match search bar width
        child: CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: const Offset(0, 60),
          child: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(12),
            child: Container(
              constraints: const BoxConstraints(maxHeight: 300),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[300]!),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: _searchResults.length,
                separatorBuilder: (_, __) => Divider(height: 1, color: Colors.grey[300]),
                itemBuilder: (context, index) {
                  final area = _searchResults[index];
                  final name = area['name'] as String;
                  
              return 
              
InkWell(
  onTap: () {
    final selectedName = area['name'] as String;
    debugPrint('🖱️ Dropdown clicked: "$selectedName"');
    debugPrint('🗺️ Map state exists: ${_mapKey.currentState != null}');
    
    // Close UI first to prevent blocking
    _removeOverlay();
    _searchFocusNode.unfocus();
    
    // Update search field
    _searchController.text = selectedName;
    
    // Clear results AFTER a short delay to ensure map can process
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        setState(() {
          _searchResults = [];
        });
        
        // Navigate to location
        if (_mapKey.currentState != null) {
          _mapKey.currentState!.focusOnAreaByName(selectedName);
          debugPrint('✅ Navigating to: $selectedName');
        } else {
          debugPrint('❌ Map state is null! Retrying...');
          
          // Retry after map loads
          Future.delayed(const Duration(milliseconds: 500), () {
            if (_mapKey.currentState != null) {
              _mapKey.currentState!.focusOnAreaByName(selectedName);
              debugPrint('✅ Retry successful: $selectedName');
            } else {
              debugPrint('❌ Map still not ready');
            }
          });
        }
      }
    });
  },
  child: Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    child: Row(
      children: [
        const Icon(
          Icons.location_on,
          size: 18,
          color: Color(0xFF718096),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            name,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Color(0xFF2D3748),
            ),
          ),
        ),
      ],
    ),
  ),
);
                },
              ),
            ),
          ),
        ),
      ),
    );

    overlay.insert(_overlayEntry!);
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
  }

  Widget _buildSidebarButton({
    required String title,
    required VoidCallback onPressed,
    bool isActive = false,
    IconData? icon,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: 
        
        InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isActive
                  ? const Color(0xFFB60825).withOpacity(0.1)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: isActive
                  ? Border.all(
                      color: const Color(0xFFB60825).withOpacity(0.2),
                    )
                  : null,
            ),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 20,
                    color: isActive ? const Color(0xFFB60825) : Colors.grey[600],
                  ),
                  const SizedBox(width: 12),
                ],
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                    color: isActive ? const Color(0xFFB60825) : Colors.grey[700],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            // Main Content
            Expanded(
              child: Container(
                height: screenHeight,
                width: screenWidth,
                color: const Color(0xFFF7FAFC),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Section
                      Row(
                        children: [
                          _buildSidebarButton(
                            title: 'Back',
                            icon: Icons.logout,
                            isActive: false,
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => Dashboard(),
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 16),

                          // Title section expanded a little
                          Expanded(
                            flex: 2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text(
                                  'Pin Map',
                                  style: TextStyle(
                                    fontSize: 25,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF2D3748),
                                  ),
                                ),
                                Text(
                                  'Visualize disease distribution and patient density',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Color(0xFF718096),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Search bar takes remaining space
                          Expanded(
                            flex: 3,
                            child: CompositedTransformTarget(
                              link: _layerLink,
                              child: 
                              
                              TextField(
                                controller: _searchController,
                                focusNode: _searchFocusNode,
                                onChanged: (value) {
                                  _searchLocations(value.trim());
                                },
                                onSubmitted: (_) {
  final selectedName = _searchResults.isNotEmpty 
      ? _searchResults[0]['name'] 
      : _searchController.text.trim();
  
  // Navigate FIRST
  _mapKey.currentState?.focusOnAreaByName(selectedName);
  
  // Then update UI
  setState(() {
    _searchController.text = selectedName;
    _searchResults = [];
  });
  
  // Close last
  _removeOverlay();
  _searchFocusNode.unfocus();
},
                                decoration: InputDecoration(
                                  hintText: 'Search locations...',
                                  prefixIcon: const Icon(Icons.search, color: Color(0xFF718096)),
                                  suffixIcon: _searchController.text.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(Icons.clear, color: Color(0xFF718096)),
                                          onPressed: () {
                                            _searchController.clear();
                                            setState(() {
                                              _searchResults = [];
                                            });
                                            _removeOverlay();
                                          },
                                        )
                                      : null,
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Main content row
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(width: 16),
                          
                          // Map container
                          Expanded(
                            child: Container(
                              height: screenHeight * 0.8,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.grey.withOpacity(0.1),
                                    spreadRadius: 1,
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: HeatMapScreen(key: _mapKey),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}