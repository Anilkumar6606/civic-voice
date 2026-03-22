  Widget _buildReportsList() {
    if (_currentAdmin == null) return const SizedBox.shrink();

    // Filter reports based on selected filter
    final filteredReports = _selectedReportFilter == 'all' 
        ? _reports 
        : _reports.where((report) {
            switch (_selectedReportFilter) {
              case 'pending':
                return report.status == ReportStatus.submitted;
              case 'in_progress':
                return report.status == ReportStatus.inProgress;
              case 'resolved':
                return report.status == ReportStatus.resolved;
              default:
                return true;
            }
          }).toList();

    if (filteredReports.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.inbox_outlined,
              size: 64,
              color: Colors.white.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'No reports found',
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Total reports in memory: ${_reports.length}',
              style: TextStyle(
                color: Colors.white.withOpacity(0.5),
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      itemCount: filteredReports.length,
      itemBuilder: (context, index) {
        final report = filteredReports[index];
        return _buildReportCard(report);
      },
    );
  }