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
  String query = "";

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
        child: InkWell(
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
                          child: TextField(
                            controller: _searchController,
                            onSubmitted: (_) {
                              _mapKey.currentState?.focusOnAreaByName(
                                _searchController.text.trim(),
                              );
                            },
                            decoration: InputDecoration(
                              hintText: 'Search locations...',
                              prefixIcon: const Icon(Icons.search, color: Color(0xFF718096)),
                              filled: true,
                              fillColor: Colors.white,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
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