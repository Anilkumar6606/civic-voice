import 'package:flutter/material.dart';
import '../models/language.dart';
import '../utils/theme.dart';

class LanguageSelector extends StatefulWidget {
  final SupportedLanguage primaryLanguage;
  final SupportedLanguage? secondaryLanguage;
  final Function(SupportedLanguage primary, SupportedLanguage? secondary) onLanguagesChanged;

  const LanguageSelector({
    Key? key,
    required this.primaryLanguage,
    this.secondaryLanguage,
    required this.onLanguagesChanged,
  }) : super(key: key);

  @override
  State<LanguageSelector> createState() => _LanguageSelectorState();
}

class _LanguageSelectorState extends State<LanguageSelector>
    with TickerProviderStateMixin {
  late SupportedLanguage _selectedPrimary;
  SupportedLanguage? _selectedSecondary;
  final TextEditingController _searchController = TextEditingController();
  List<SupportedLanguage> _filteredLanguages = ChatbotLanguages.supported;
  String _activeTab = 'primary';

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _selectedPrimary = widget.primaryLanguage;
    _selectedSecondary = widget.secondaryLanguage;
    _tabController = TabController(length: 2, vsync: this);
    _searchController.addListener(_filterLanguages);
  }

  void _filterLanguages() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredLanguages = ChatbotLanguages.supported;
      } else {
        _filteredLanguages = ChatbotLanguages.searchLanguages(query);
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.8,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        children: [
          _buildHeader(),
          _buildTabBar(),
          _buildSearchBar(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildLanguageList(isPrimary: true),
                _buildLanguageList(isPrimary: false),
              ],
            ),
          ),
          _buildFooter(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Language Settings',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryColor,
              ),
            ),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.close),
            style: IconButton.styleFrom(
              backgroundColor: Colors.grey[100],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        controller: _tabController,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.grey[600],
        indicator: BoxDecoration(
          color: AppTheme.primaryColor,
          borderRadius: BorderRadius.circular(10),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        tabs: [
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.language, size: 18),
                const SizedBox(width: 8),
                const Text('Primary'),
                const SizedBox(width: 4),
                Text(_selectedPrimary.flag),
              ],
            ),
          ),
          Tab(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.translate, size: 18),
                const SizedBox(width: 8),
                const Text('Secondary'),
                const SizedBox(width: 4),
                Text(_selectedSecondary?.flag ?? '🌍'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.all(20),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Search languages...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  onPressed: () {
                    _searchController.clear();
                  },
                  icon: const Icon(Icons.clear),
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey[300]!),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: Colors.grey[300]!),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppTheme.primaryColor),
          ),
        ),
      ),
    );
  }

  Widget _buildLanguageList({required bool isPrimary}) {
    return Column(
      children: [
        if (!isPrimary) _buildSecondaryLanguageToggle(),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: _filteredLanguages.length,
            itemBuilder: (context, index) {
              final language = _filteredLanguages[index];
              final isSelected = isPrimary
                  ? language == _selectedPrimary
                  : language == _selectedSecondary;

              return _buildLanguageItem(
                language: language,
                isSelected: isSelected,
                onTap: () => _selectLanguage(language, isPrimary),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSecondaryLanguageToggle() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.primaryColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.primaryColor.withOpacity(0.2),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.auto_awesome,
            color: AppTheme.primaryColor,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Auto-Translation',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primaryColor,
                  ),
                ),
                Text(
                  'Automatically translate messages to secondary language',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _selectedSecondary != null,
            onChanged: (value) {
              setState(() {
                if (!value) {
                  _selectedSecondary = null;
                } else if (_selectedSecondary == null) {
                  // Auto-select a different language
                  _selectedSecondary = ChatbotLanguages.supported
                      .firstWhere((lang) => lang != _selectedPrimary);
                }
              });
            },
            activeColor: AppTheme.primaryColor,
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageItem({
    required SupportedLanguage language,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected 
              ? AppTheme.primaryColor 
              : Colors.grey[300]!,
          width: isSelected ? 2 : 1,
        ),
        color: isSelected 
            ? AppTheme.primaryColor.withOpacity(0.05) 
            : Colors.transparent,
      ),
      child: ListTile(
        onTap: onTap,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isSelected 
                ? AppTheme.primaryColor.withOpacity(0.1) 
                : Colors.grey[100],
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            language.flag,
            style: const TextStyle(fontSize: 20),
          ),
        ),
        title: Text(
          language.name,
          style: TextStyle(
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected ? AppTheme.primaryColor : Colors.black87,
          ),
        ),
        subtitle: Text(
          language.nativeName,
          style: TextStyle(
            color: isSelected 
                ? AppTheme.primaryColor.withOpacity(0.7) 
                : Colors.grey[600],
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (language.isSTTSupported)
              Icon(
                Icons.mic,
                size: 16,
                color: isSelected ? AppTheme.primaryColor : Colors.grey[400],
              ),
            const SizedBox(width: 4),
            if (language.isTTSSupported)
              Icon(
                Icons.volume_up,
                size: 16,
                color: isSelected ? AppTheme.primaryColor : Colors.grey[400],
              ),
            const SizedBox(width: 8),
            if (isSelected)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: AppTheme.primaryColor,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check,
                  color: Colors.white,
                  size: 16,
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _selectLanguage(SupportedLanguage language, bool isPrimary) {
    setState(() {
      if (isPrimary) {
        _selectedPrimary = language;
        // If secondary is same as new primary, clear it
        if (_selectedSecondary == language) {
          _selectedSecondary = null;
        }
      } else {
        // Don't allow selecting the same language as primary
        if (language != _selectedPrimary) {
          _selectedSecondary = language;
        }
      }
    });
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          _buildSelectedLanguagesPreview(),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: const BorderSide(color: AppTheme.primaryColor),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: _applyChanges,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text(
                    'Apply',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedLanguagesPreview() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Selected Languages:',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _buildLanguagePreview(
                  label: 'Primary',
                  language: _selectedPrimary,
                  icon: Icons.language,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildLanguagePreview(
                  label: 'Secondary',
                  language: _selectedSecondary,
                  icon: Icons.translate,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLanguagePreview({
    required String label,
    required SupportedLanguage? language,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: language != null 
            ? AppTheme.primaryColor.withOpacity(0.05) 
            : Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: language != null 
              ? AppTheme.primaryColor.withOpacity(0.2) 
              : Colors.grey[300]!,
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: language != null ? AppTheme.primaryColor : Colors.grey[400],
            size: 20,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: language != null ? AppTheme.primaryColor : Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          if (language != null) ...[
            Text(
              language.flag,
              style: const TextStyle(fontSize: 16),
            ),
            Text(
              language.name,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ] else ...[
            Text(
              '—',
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[400],
              ),
            ),
            Text(
              'None',
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[500],
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _applyChanges() {
    widget.onLanguagesChanged(_selectedPrimary, _selectedSecondary);
    Navigator.pop(context);
  }
}