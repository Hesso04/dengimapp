import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_interests.dart';
import '../../../core/theme/app_colors.dart';
import '../../payment/premium_offer_screen.dart';

/// Advanced Discovery Filters Modal — Calm Monochrome Light/Dark Design
class AdvancedFiltersModal extends StatefulWidget {
  final Map<String, dynamic> currentFilters;
  final Function(Map<String, dynamic>) onApplyFilters;
  final bool isPremium;

  const AdvancedFiltersModal({
    super.key,
    required this.currentFilters,
    required this.onApplyFilters,
    this.isPremium = false,
  });

  @override
  State<AdvancedFiltersModal> createState() => _AdvancedFiltersModalState();
}

class _AdvancedFiltersModalState extends State<AdvancedFiltersModal> {
  late RangeValues _ageRange;
  late double _distance;
  late String _gender;
  late List<String> _selectedInterests;
  late String? _relationshipGoal;
  late bool _verifiedOnly;
  late bool _hasPhotoOnly;
  late bool _onlineOnly;

  final List<String> _allInterests = AppInterests.all;

  final List<Map<String, String>> _relationshipGoals = const [
    {'id': 'all', 'label': 'Tümü'},
    {'id': 'serious', 'label': 'Ciddi İlişki'},
    {'id': 'casual', 'label': 'Eğlence'},
    {'id': 'chat', 'label': 'Sohbet'},
    {'id': 'unsure', 'label': 'Akışına Bıraktım'},
  ];

  @override
  void initState() {
    super.initState();
    final double minAge = (widget.currentFilters['minAge'] ?? 18).toDouble().clamp(18.0, 80.0);
    final double maxAge = (widget.currentFilters['maxAge'] ?? 50).toDouble().clamp(minAge, 80.0);
    _ageRange = RangeValues(minAge, maxAge);
    _distance = (widget.currentFilters['maxDistance'] ?? 100).toDouble().clamp(1.0, 500.0);
    _gender = (widget.currentFilters['gender'] ?? 'all').toString();
    _selectedInterests = List<String>.from(widget.currentFilters['interests'] ?? []);
    _relationshipGoal = widget.currentFilters['relationshipGoal']?.toString();
    _verifiedOnly = widget.currentFilters['verifiedOnly'] ?? false;
    _hasPhotoOnly = widget.currentFilters['hasPhotoOnly'] ?? true;
    _onlineOnly = widget.currentFilters['onlineOnly'] ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.cardDark : Colors.white;
    final textColor = isDark ? Colors.white : AppColors.black;
    final mutedColor = isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: borderColor, width: 1.0)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 10),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: isDark ? Colors.white24 : Colors.black12,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Filtreler',
                  style: GoogleFonts.outfit(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: textColor,
                    letterSpacing: -0.4,
                  ),
                ),
                TextButton(
                  onPressed: _resetFilters,
                  style: TextButton.styleFrom(
                    foregroundColor: mutedColor,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  ),
                  child: Text(
                    'Sıfırla',
                    style: GoogleFonts.outfit(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(color: borderColor, height: 1, thickness: 1),

          // Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Yaş Aralığı
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildSectionHeader('Yaş Aralığı', textColor),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: borderColor),
                        ),
                        child: Text(
                          '${_ageRange.start.round()} - ${_ageRange.end.round()}',
                          style: GoogleFonts.outfit(
                            color: textColor,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SliderTheme(
                    data: SliderThemeData(
                      thumbColor: textColor,
                      activeTrackColor: textColor,
                      inactiveTrackColor: isDark ? Colors.white12 : const Color(0xFFE4E4E7),
                      activeTickMarkColor: Colors.transparent,
                      inactiveTickMarkColor: Colors.transparent,
                      trackHeight: 4,
                      rangeThumbShape: const RoundRangeSliderThumbShape(enabledThumbRadius: 9),
                    ),
                    child: RangeSlider(
                      values: _ageRange,
                      min: 18,
                      max: 80,
                      divisions: 62,
                      onChanged: (RangeValues values) {
                        setState(() => _ageRange = values);
                      },
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Mesafe
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildSectionHeader('Maksimum Mesafe', textColor),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: borderColor),
                        ),
                        child: Text(
                          '${_distance.round()} km',
                          style: GoogleFonts.outfit(
                            color: textColor,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SliderTheme(
                    data: SliderThemeData(
                      thumbColor: textColor,
                      activeTrackColor: textColor,
                      inactiveTrackColor: isDark ? Colors.white12 : const Color(0xFFE4E4E7),
                      activeTickMarkColor: Colors.transparent,
                      inactiveTickMarkColor: Colors.transparent,
                      trackHeight: 4,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
                    ),
                    child: Slider(
                      value: _distance,
                      min: 1,
                      max: 500,
                      onChanged: (value) {
                        setState(() => _distance = value);
                      },
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Cinsiyet (taşmayan, dengeli)
                  _buildSectionHeader('Cinsiyet', textColor),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _buildGenderChip('all', 'Tümü', Icons.people_outline_rounded),
                      const SizedBox(width: 10),
                      _buildGenderChip('male', 'Erkek', Icons.male_rounded),
                      const SizedBox(width: 10),
                      _buildGenderChip('female', 'Kadın', Icons.female_rounded),
                    ],
                  ),

                  const SizedBox(height: 28),

                  // İlişki Hedefi
                  _buildSectionHeader('İlişki Hedefi', textColor),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _relationshipGoals.map((goal) {
                      final isAll = goal['id'] == 'all';
                      final isSelected = isAll
                          ? (_relationshipGoal == null || _relationshipGoal == 'all')
                          : _relationshipGoal == goal['id'];
                      final isLocked = !widget.isPremium && !isAll;
                      return GestureDetector(
                        onTap: () {
                          if (isLocked) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const PremiumOfferScreen()),
                            );
                            return;
                          }
                          setState(() {
                            _relationshipGoal = isAll ? null : (isSelected ? null : goal['id']);
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: isSelected ? textColor : surfaceColor,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected ? textColor : borderColor,
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                goal['label']!,
                                style: GoogleFonts.outfit(
                                  color: isSelected ? bgColor : textColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              if (isLocked) ...[
                                const SizedBox(width: 6),
                                Icon(Icons.lock_outline_rounded, color: mutedColor, size: 14),
                              ],
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 28),

                  // İlgi Alanları (Ortak AppInterests listesi)
                  _buildSectionHeader('İlgi Alanları (${_selectedInterests.length})', textColor),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _allInterests.map((interest) {
                      final isSelected = _selectedInterests.contains(interest);
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            if (isSelected) {
                              _selectedInterests.remove(interest);
                            } else {
                              _selectedInterests.add(interest);
                            }
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected ? textColor : surfaceColor,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected ? textColor : borderColor,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            interest,
                            style: GoogleFonts.outfit(
                              color: isSelected ? bgColor : textColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 28),

                  // Hızlı Filtreler
                  _buildSectionHeader('Hızlı Filtreler', textColor),
                  const SizedBox(height: 12),
                  _buildToggleOption(
                    'Sadece doğrulanmış profiller',
                    Icons.verified_outlined,
                    _verifiedOnly,
                    (value) => setState(() => _verifiedOnly = value),
                  ),
                  const SizedBox(height: 10),
                  _buildToggleOption(
                    'Fotoğrafı olanlar',
                    Icons.photo_outlined,
                    _hasPhotoOnly,
                    (value) => setState(() => _hasPhotoOnly = value),
                  ),
                  const SizedBox(height: 10),
                  _buildToggleOption(
                    'Sadece çevrimiçi',
                    Icons.circle_outlined,
                    _onlineOnly,
                    (value) => setState(() => _onlineOnly = value),
                    isPremiumOnly: true,
                  ),
                ],
              ),
            ),
          ),

          // Uygula butonu
          Container(
            padding: EdgeInsets.fromLTRB(20, 14, 20, 14 + MediaQuery.of(context).padding.bottom),
            decoration: BoxDecoration(
              color: bgColor,
              border: Border(top: BorderSide(color: borderColor, width: 1.0)),
            ),
            child: ElevatedButton(
              onPressed: _applyFilters,
              style: ElevatedButton.styleFrom(
                backgroundColor: textColor,
                foregroundColor: bgColor,
                minimumSize: const Size(double.infinity, 52),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(
                'Filtreleri Uygula',
                style: GoogleFonts.outfit(
                  fontWeight: FontWeight.w700,
                  fontSize: 15.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, Color textColor) {
    return Text(
      title,
      style: GoogleFonts.outfit(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: textColor,
      ),
    );
  }

  Widget _buildGenderChip(String value, String label, IconData icon) {
    final isSelected = _gender == value;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppColors.cardDark : Colors.white;
    final textColor = isDark ? Colors.white : AppColors.black;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _gender = value),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          decoration: BoxDecoration(
            color: isSelected ? textColor : surfaceColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? textColor : borderColor,
              width: 1.0,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: isSelected ? bgColor : textColor, size: 22),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: GoogleFonts.outfit(
                    color: isSelected ? bgColor : textColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildToggleOption(
    String label,
    IconData icon,
    bool value,
    Function(bool) onChanged, {
    bool isPremiumOnly = false,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final textColor = isDark ? Colors.white : AppColors.black;
    final mutedColor = isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor, width: 1.0),
      ),
      child: Row(
        children: [
          Icon(icon, color: textColor, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      color: textColor,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (isPremiumOnly && !widget.isPremium) ...[
                  const SizedBox(width: 6),
                  Icon(Icons.lock_outline_rounded, color: mutedColor, size: 15),
                ],
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: (val) {
              if (isPremiumOnly && !widget.isPremium) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PremiumOfferScreen()),
                );
                return;
              }
              onChanged(val);
            },
          ),
        ],
      ),
    );
  }

  void _resetFilters() {
    setState(() {
      _ageRange = const RangeValues(18, 50);
      _distance = 100;
      _gender = 'all';
      _selectedInterests = [];
      _relationshipGoal = null;
      _verifiedOnly = false;
      _hasPhotoOnly = true;
      _onlineOnly = false;
    });
  }

  void _applyFilters() {
    final filters = {
      'minAge': _ageRange.start.round(),
      'maxAge': _ageRange.end.round(),
      'maxDistance': _distance.round(),
      'gender': _gender,
      'interests': _selectedInterests,
      'relationshipGoal': _relationshipGoal,
      'verifiedOnly': _verifiedOnly,
      'hasPhotoOnly': _hasPhotoOnly,
      'onlineOnly': _onlineOnly,
    };

    widget.onApplyFilters(filters);
    Navigator.pop(context);
  }
}
