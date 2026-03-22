import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../utils/theme.dart';

class AdminAnalyticsScreen extends StatefulWidget {
  const AdminAnalyticsScreen({super.key});

  @override
  State<AdminAnalyticsScreen> createState() => _AdminAnalyticsScreenState();
}

class _AdminAnalyticsScreenState extends State<AdminAnalyticsScreen>
    with TickerProviderStateMixin {
  
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  
  String _selectedTimeRange = '7d';
  String _selectedMetric = 'reports';
  bool _showDetails = false;

  // Sample analytics data
  final Map<String, List<FlSpot>> _chartData = {
    'reports': [
      const FlSpot(0, 15),
      const FlSpot(1, 22),
      const FlSpot(2, 18),
      const FlSpot(3, 30),
      const FlSpot(4, 25),
      const FlSpot(5, 35),
      const FlSpot(6, 40),
    ],
    'resolutions': [
      const FlSpot(0, 12),
      const FlSpot(1, 18),
      const FlSpot(2, 15),
      const FlSpot(3, 25),
      const FlSpot(4, 22),
      const FlSpot(5, 28),
      const FlSpot(6, 32),
    ],
    'users': [
      const FlSpot(0, 45),
      const FlSpot(1, 52),
      const FlSpot(2, 48),
      const FlSpot(3, 65),
      const FlSpot(4, 58),
      const FlSpot(5, 70),
      const FlSpot(6, 75),
    ],
  };

  final List<Map<String, dynamic>> _departmentPerformance = [
    {
      'name': 'Public Works',
      'reportsReceived': 45,
      'reportsResolved': 38,
      'avgResolutionTime': 2.5,
      'efficiency': 84.4,
      'trend': 'up',
    },
    {
      'name': 'Water Department',
      'reportsReceived': 32,
      'reportsResolved': 30,
      'avgResolutionTime': 1.8,
      'efficiency': 93.8,
      'trend': 'up',
    },
    {
      'name': 'Traffic Department',
      'reportsReceived': 28,
      'reportsResolved': 22,
      'avgResolutionTime': 3.2,
      'efficiency': 78.6,
      'trend': 'down',
    },
    {
      'name': 'Parks Department',
      'reportsReceived': 18,
      'reportsResolved': 16,
      'avgResolutionTime': 2.1,
      'efficiency': 88.9,
      'trend': 'stable',
    },
    {
      'name': 'Sanitation',
      'reportsReceived': 22,
      'reportsResolved': 20,
      'avgResolutionTime': 1.9,
      'efficiency': 90.9,
      'trend': 'up',
    },
  ];

  final List<Map<String, dynamic>> _topReportCategories = [
    {'name': 'Infrastructure', 'count': 35, 'percentage': 28.5},
    {'name': 'Traffic', 'count': 28, 'percentage': 22.8},
    {'name': 'Environment', 'count': 22, 'percentage': 17.9},
    {'name': 'Water & Utilities', 'count': 20, 'percentage': 16.3},
    {'name': 'Public Safety', 'count': 18, 'percentage': 14.6},
  ];

  final List<Map<String, dynamic>> _recentInsights = [
    {
      'title': 'Peak Reporting Hours',
      'description': 'Most reports are submitted between 9 AM - 11 AM and 3 PM - 5 PM',
      'icon': Icons.schedule,
      'type': 'info',
    },
    {
      'title': 'Resolution Time Improving',
      'description': 'Average resolution time decreased by 15% compared to last month',
      'icon': Icons.trending_up,
      'type': 'positive',
    },
    {
      'title': 'High Priority Reports',
      'description': '8 high priority reports require immediate attention',
      'icon': Icons.warning,
      'type': 'warning',
    },
    {
      'title': 'User Engagement',
      'description': 'User engagement increased by 23% with new reporting features',
      'icon': Icons.people,
      'type': 'positive',
    },
  ];

  @override
  void initState() {
    super.initState();
    _setupAnimations();
  }

  void _setupAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));
    
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analytics Dashboard'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () {
              setState(() => _showDetails = !_showDetails);
            },
            icon: Icon(
              _showDetails ? Icons.visibility : Icons.visibility_outlined,
            ),
          ),
          IconButton(
            onPressed: _exportData,
            icon: const Icon(Icons.download),
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppTheme.primaryColor.withOpacity(0.1),
              Colors.white,
            ],
          ),
        ),
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth > 1200) {
                return _buildDesktopLayout();
              } else if (constraints.maxWidth > 768) {
                return _buildTabletLayout();
              } else {
                return _buildMobileLayout();
              }
            },
          ),
        ),
      ),
    );
  }

  Widget _buildMobileLayout() {
    return Column(
      children: [
        _buildFilters(),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                _buildQuickStats(),
                const SizedBox(height: 20),
                _buildMainChart(),
                const SizedBox(height: 20),
                _buildDepartmentPerformance(),
                const SizedBox(height: 20),
                _buildCategoryBreakdown(),
                const SizedBox(height: 20),
                _buildInsights(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTabletLayout() {
    return Column(
      children: [
        _buildFilters(),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                _buildQuickStats(),
                const SizedBox(height: 20),
                _buildMainChart(),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(child: _buildDepartmentPerformance()),
                    const SizedBox(width: 20),
                    Expanded(child: _buildCategoryBreakdown()),
                  ],
                ),
                const SizedBox(height: 20),
                _buildInsights(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopLayout() {
    return Column(
      children: [
        _buildFilters(),
        Expanded(
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _buildQuickStats(),
                      const SizedBox(height: 20),
                      _buildMainChart(),
                      const SizedBox(height: 20),
                      _buildDepartmentPerformance(),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                flex: 1,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      _buildCategoryBreakdown(),
                      const SizedBox(height: 20),
                      _buildInsights(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFilters() {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: _buildFilterDropdown('Time Range', _selectedTimeRange, [
              '24h', '7d', '30d', '3m', '6m', '1y'
            ], (value) {
              setState(() => _selectedTimeRange = value ?? '7d');
            }),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildFilterDropdown('Metric', _selectedMetric, [
              'reports', 'resolutions', 'users', 'performance'
            ], (value) {
              setState(() => _selectedMetric = value ?? 'reports');
            }),
          ),
          const SizedBox(width: 12),
          ElevatedButton.icon(
            onPressed: _refreshData,
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Refresh'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterDropdown(String label, String value, List<String> items, Function(String?) onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          hint: Text(label),
          isExpanded: true,
          onChanged: onChanged,
          items: items.map((item) => DropdownMenuItem(
            value: item,
            child: Text(item.toUpperCase()),
          )).toList(),
        ),
      ),
    );
  }

  Widget _buildQuickStats() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final crossAxisCount = constraints.maxWidth > 768 ? 4 : 2;
          return GridView.count(
            crossAxisCount: crossAxisCount,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.2,
            children: [
              _buildStatCard('Total Reports', '245', '+12%', Colors.blue, Icons.report),
              _buildStatCard('Resolved', '198', '+8%', Colors.green, Icons.check_circle),
              _buildStatCard('Avg Resolution', '2.3 days', '-15%', Colors.orange, Icons.schedule),
              _buildStatCard('Active Users', '1,247', '+23%', Colors.purple, Icons.people),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatCard(String title, String value, String change, Color color, IconData icon) {
    final isPositive = change.startsWith('+');
    final changeColor = isPositive ? Colors.green : Colors.red;
    
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 24),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: changeColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    change,
                    style: TextStyle(
                      color: changeColor,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainChart() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '${_selectedMetric.toUpperCase()} TREND',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Last $_selectedTimeRange',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 200,
                child: LineChart(
                  LineChartData(
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: 10,
                      getDrawingHorizontalLine: (value) {
                        return FlLine(
                          color: Colors.grey.shade300,
                          strokeWidth: 1,
                        );
                      },
                    ),
                    titlesData: FlTitlesData(
                      show: true,
                      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 30,
                          interval: 1,
                          getTitlesWidget: (double value, TitleMeta meta) {
                            const style = TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            );
                            Widget text;
                            switch (value.toInt()) {
                              case 0:
                                text = const Text('Mon', style: style);
                                break;
                              case 1:
                                text = const Text('Tue', style: style);
                                break;
                              case 2:
                                text = const Text('Wed', style: style);
                                break;
                              case 3:
                                text = const Text('Thu', style: style);
                                break;
                              case 4:
                                text = const Text('Fri', style: style);
                                break;
                              case 5:
                                text = const Text('Sat', style: style);
                                break;
                              case 6:
                                text = const Text('Sun', style: style);
                                break;
                              default:
                                text = const Text('', style: style);
                                break;
                            }
                            return SideTitleWidget(
                              axisSide: meta.axisSide,
                              child: text,
                            );
                          },
                        ),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          interval: 10,
                          getTitlesWidget: (double value, TitleMeta meta) {
                            return Text(
                              value.toInt().toString(),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            );
                          },
                          reservedSize: 42,
                        ),
                      ),
                    ),
                    borderData: FlBorderData(
                      show: true,
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    minX: 0,
                    maxX: 6,
                    minY: 0,
                    maxY: 80,
                    lineBarsData: [
                      LineChartBarData(
                        spots: _chartData[_selectedMetric] ?? _chartData['reports']!,
                        isCurved: true,
                        gradient: LinearGradient(
                          colors: [
                            AppTheme.primaryColor,
                            AppTheme.primaryColor.withOpacity(0.6),
                          ],
                        ),
                        barWidth: 3,
                        isStrokeCapRound: true,
                        dotData: const FlDotData(show: true),
                        belowBarData: BarAreaData(
                          show: true,
                          gradient: LinearGradient(
                            colors: [
                              AppTheme.primaryColor.withOpacity(0.3),
                              AppTheme.primaryColor.withOpacity(0.1),
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDepartmentPerformance() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'DEPARTMENT PERFORMANCE',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              ...(_departmentPerformance.map((dept) => _buildDepartmentRow(dept))),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDepartmentRow(Map<String, dynamic> dept) {
    Color trendColor;
    IconData trendIcon;
    switch (dept['trend']) {
      case 'up':
        trendColor = Colors.green;
        trendIcon = Icons.trending_up;
        break;
      case 'down':
        trendColor = Colors.red;
        trendIcon = Icons.trending_down;
        break;
      default:
        trendColor = Colors.orange;
        trendIcon = Icons.trending_flat;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  dept['name'],
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: trendColor.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(trendIcon, size: 12, color: trendColor),
                    const SizedBox(width: 4),
                    Text(
                      '${dept['efficiency']}%',
                      style: TextStyle(
                        color: trendColor,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildDepartmentMetric('Received', dept['reportsReceived'].toString()),
              ),
              Expanded(
                child: _buildDepartmentMetric('Resolved', dept['reportsResolved'].toString()),
              ),
              Expanded(
                child: _buildDepartmentMetric('Avg Time', '${dept['avgResolutionTime']}d'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: dept['efficiency'] / 100,
            backgroundColor: Colors.grey.shade300,
            valueColor: AlwaysStoppedAnimation<Color>(trendColor),
          ),
        ],
      ),
    );
  }

  Widget _buildDepartmentMetric(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryBreakdown() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'REPORT CATEGORIES',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 200,
                child: PieChart(
                  PieChartData(
                    sections: _topReportCategories.map((category) {
                      final colors = [Colors.blue, Colors.green, Colors.orange, Colors.purple, Colors.red];
                      final colorIndex = _topReportCategories.indexOf(category) % colors.length;
                      return PieChartSectionData(
                        value: category['percentage'],
                        title: '${category['percentage']}%',
                        color: colors[colorIndex],
                        radius: 60,
                        titleStyle: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      );
                    }).toList(),
                    sectionsSpace: 2,
                    centerSpaceRadius: 40,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ..._topReportCategories.map((category) {
                final colors = [Colors.blue, Colors.green, Colors.orange, Colors.purple, Colors.red];
                final colorIndex = _topReportCategories.indexOf(category) % colors.length;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: colors[colorIndex],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          category['name'],
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Text(
                        '${category['count']}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInsights() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      child: Card(
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'INSIGHTS & ALERTS',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              ..._recentInsights.map((insight) => _buildInsightItem(insight)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInsightItem(Map<String, dynamic> insight) {
    Color color;
    switch (insight['type']) {
      case 'positive':
        color = Colors.green;
        break;
      case 'warning':
        color = Colors.orange;
        break;
      case 'info':
        color = Colors.blue;
        break;
      default:
        color = Colors.grey;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(insight['icon'], color: color, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  insight['title'],
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  insight['description'],
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _refreshData() {
    setState(() {
      // Simulate data refresh
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Data refreshed'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _exportData() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export Analytics Data'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Choose export format:'),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.table_chart),
              title: const Text('CSV Report'),
              onTap: () {
                Navigator.of(context).pop();
                _showExportSuccess('CSV');
              },
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf),
              title: const Text('PDF Report'),
              onTap: () {
                Navigator.of(context).pop();
                _showExportSuccess('PDF');
              },
            ),
            ListTile(
              leading: const Icon(Icons.data_object),
              title: const Text('JSON Data'),
              onTap: () {
                Navigator.of(context).pop();
                _showExportSuccess('JSON');
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _showExportSuccess(String format) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$format export started - you will receive the file shortly'),
        backgroundColor: Colors.green,
      ),
    );
  }
}