import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../models/models.dart';
import '../services/azkar_api.dart';
import '../widgets/app_drawer.dart';
import '../widgets/bottom_nav_bar.dart';

class AzkarScreen extends StatefulWidget {
  const AzkarScreen({super.key});

  @override
  State<AzkarScreen> createState() => _AzkarScreenState();
}

class _AzkarScreenState extends State<AzkarScreen> {
  String activeTab = 'morning';
  Map<String, List<Zikr>> azkarData = {};
  bool isLoading = true;

  final List<Map<String, dynamic>> tabs = [
    {'key': 'morning', 'label': 'أذكار الصباح', 'icon': FontAwesomeIcons.sun},
    {'key': 'evening', 'label': 'أذكار المساء', 'icon': FontAwesomeIcons.moon},
    {'key': 'sleep', 'label': 'أذكار النوم', 'icon': FontAwesomeIcons.bed},
    {'key': 'tasbih', 'label': 'التسبيح', 'icon': FontAwesomeIcons.star},
    {'key': 'afterPrayer', 'label': 'بعد الصلاة', 'icon': FontAwesomeIcons.handsPraying},
    {'key': 'general', 'label': 'أذكار عامة', 'icon': FontAwesomeIcons.bookOpen},
  ];

  @override
  void initState() {
    super.initState();
    loadAzkar();
  }

  Future<void> loadAzkar() async {
    final data = await AzkarApi.getAzkar();
    setState(() {
      azkarData = data;
      isLoading = false;
    });
  }

  void _copyZikr(Zikr zikr) {
    final text = '${zikr.text}\n(${zikr.count} مرة)'
        '${zikr.reference != null ? '\n[${zikr.reference}]' : ''}';
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white, size: 18),
            SizedBox(width: 8),
            Text('تم نسخ الذكر'),
          ],
        ),
        backgroundColor: const Color(0xFF1b4332),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _shareZikr(Zikr zikr) {
    final text = '${zikr.text}\n\n'
        '📿 العدد: ${zikr.count} مرة'
        '${zikr.reference != null ? '\n📚 المرجع: ${zikr.reference}' : ''}'
        '${zikr.benefit != null ? '\n✨ الفائدة: ${zikr.benefit}' : ''}'
        '\n\nمن تطبيق دليلك 🌙';
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.share, color: Colors.white, size: 18),
            SizedBox(width: 8),
            Text('تم نسخ الذكر للمشاركة'),
          ],
        ),
        backgroundColor: const Color(0xFFC5A059),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF121212) : const Color(0xFFF9F7F2);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: const Text('الأذكار اليومية',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        foregroundColor: const Color(0xFF1b4332),
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(
              color: isDark ? Colors.grey[800] : Colors.grey[300], height: 1),
        ),
      ),
      drawer: const AppDrawer(),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF1b4332)))
          : Column(
              children: [
                // ===== Tabs =====
                Container(
                  height: 58,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    itemCount: tabs.length,
                    itemBuilder: (context, index) {
                      final tab = tabs[index];
                      final isActive = activeTab == tab['key'];
                      return GestureDetector(
                        onTap: () => setState(
                            () => activeTab = tab['key'] as String),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            gradient: isActive
                                ? const LinearGradient(
                                    colors: [
                                      Color(0xFF1b4332),
                                      Color(0xFF2d6a4f)
                                    ],
                                  )
                                : null,
                            color: isActive
                                ? null
                                : isDark
                                    ? Colors.grey[800]
                                    : Colors.grey[100],
                            borderRadius: BorderRadius.circular(25),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                tab['icon'] as IconData,
                                size: 14,
                                color: isActive
                                    ? Colors.white
                                    : isDark
                                        ? Colors.grey[400]
                                        : Colors.grey[600],
                              ),
                              const SizedBox(width: 6),
                              Text(
                                tab['label'] as String,
                                style: TextStyle(
                                  color: isActive
                                      ? Colors.white
                                      : isDark
                                          ? Colors.grey[400]
                                          : Colors.grey[600],
                                  fontWeight: isActive
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // ===== Azkar List =====
                Expanded(
                  child: azkarData[activeTab]?.isEmpty ?? true
                      ? const Center(child: Text('لا توجد أذكار في هذه الفئة'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(14),
                          itemCount: azkarData[activeTab]?.length ?? 0,
                          itemBuilder: (context, index) {
                            final zikr = azkarData[activeTab]![index];
                            return _buildZikrCard(zikr, isDark);
                          },
                        ),
                ),
              ],
            ),
      bottomNavigationBar: const BottomNavBar(currentIndex: 3),
    );
  }

  Widget _buildZikrCard(Zikr zikr, bool isDark) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2A2A2A) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ===== نص الذكر =====
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
            child: Text(
              zikr.text,
              style: TextStyle(
                fontFamily: 'Amiri',
                fontSize: 20,
                height: 2,
                color: isDark ? Colors.white : const Color(0xFF1a1a1a),
              ),
              textAlign: TextAlign.justify,
              textDirection: TextDirection.rtl,
            ),
          ),

          // ===== البادجات =====
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _badge('العدد: ${zikr.count}',
                    const Color(0xFFe8f5e9), const Color(0xFF1b4332)),
                if (zikr.reference != null)
                  _badge(zikr.reference!,
                      isDark ? Colors.grey[700]! : Colors.grey[200]!,
                      isDark ? Colors.grey[300]! : Colors.grey[600]!),
              ],
            ),
          ),

          // ===== الفائدة =====
          if (zikr.benefit != null) ...[
            const SizedBox(height: 10),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 14),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF2d2500)
                    : const Color(0xFFFDF8EF),
                borderRadius: BorderRadius.circular(12),
                border: const Border(
                  right: BorderSide(color: Color(0xFFC5A059), width: 4),
                ),
              ),
              child: Text(
                '✓ ${zikr.benefit}',
                style: const TextStyle(
                  color: Color(0xFFC5A059),
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],

          // ===== أزرار النسخ والمشاركة =====
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _actionButton(
                  icon: Icons.share_rounded,
                  label: 'مشاركة',
                  color: const Color(0xFFC5A059),
                  onTap: () => _shareZikr(zikr),
                  isDark: isDark,
                ),
                const SizedBox(width: 10),
                _actionButton(
                  icon: Icons.copy_rounded,
                  label: 'نسخ',
                  color: const Color(0xFF1b4332),
                  onTap: () => _copyZikr(zikr),
                  isDark: isDark,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(String text, Color bg, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(50),
      ),
      child: Text(text,
          style: TextStyle(
              color: textColor, fontWeight: FontWeight.bold, fontSize: 12)),
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: color.withOpacity(isDark ? 0.2 : 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 5),
            Text(label,
                style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
