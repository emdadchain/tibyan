import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/arabic_utils.dart';

enum AdhkarCategory {
  morning('morning'),
  evening('evening');

  const AdhkarCategory(this.key);

  final String key;
}

class _Dhikr {
  const _Dhikr({
    required this.text,
    required this.count,
    required this.source,
    required this.isQuran,
  });

  factory _Dhikr.fromJson(Map<String, dynamic> json) => _Dhikr(
    text: json['text'] as String,
    count: json['count'] as int,
    source: json['source'] as String,
    isQuran: json['quran'] as bool? ?? false,
  );

  final String text;
  final int count;
  final String source;
  final bool isQuran;
}

/// أذكار الصباح أو المساء، مع عدّاد لكل ذكر يُنقص عند اللمس.
class AdhkarScreen extends StatefulWidget {
  const AdhkarScreen({super.key, required this.category});

  final AdhkarCategory category;

  @override
  State<AdhkarScreen> createState() => _AdhkarScreenState();
}

class _AdhkarScreenState extends State<AdhkarScreen> {
  String _title = '';
  List<_Dhikr> _items = const <_Dhikr>[];
  List<int> _remaining = const <int>[];

  @override
  void initState() {
    super.initState();
    _title = widget.category == AdhkarCategory.morning
        ? 'أذكار الصباح'
        : 'أذكار المساء';
    _load();
  }

  Future<void> _load() async {
    final raw = await rootBundle.loadString('assets/data/adhkar.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final section = data[widget.category.key] as Map<String, dynamic>;
    final items = (section['items'] as List<dynamic>)
        .map((e) => _Dhikr.fromJson(e as Map<String, dynamic>))
        .toList();
    if (!mounted) {
      return;
    }
    setState(() {
      _title = section['title'] as String;
      _items = items;
      _remaining = items.map((e) => e.count).toList();
    });
  }

  void _tap(int index) {
    if (_remaining[index] == 0) {
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _remaining[index]--);
  }

  void _reset() {
    setState(() => _remaining = _items.map((e) => e.count).toList());
  }

  @override
  Widget build(BuildContext context) {
    final done = _remaining.where((r) => r == 0).length;
    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        actions: <Widget>[
          IconButton(
            tooltip: 'إعادة العدّ',
            onPressed: _reset,
            icon: const Icon(Icons.restart_alt),
          ),
        ],
        bottom: _items.isEmpty
            ? null
            : PreferredSize(
                preferredSize: const Size.fromHeight(4),
                child: LinearProgressIndicator(
                  value: done / _items.length,
                  minHeight: 4,
                ),
              ),
      ),
      body: _items.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: _items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) => _DhikrCard(
                dhikr: _items[index],
                remaining: _remaining[index],
                onTap: () => _tap(index),
              ),
            ),
    );
  }
}

class _DhikrCard extends StatelessWidget {
  const _DhikrCard({
    required this.dhikr,
    required this.remaining,
    required this.onTap,
  });

  final _Dhikr dhikr;
  final int remaining;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final finished = remaining == 0;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 250),
      opacity: finished ? 0.55 : 1,
      child: Material(
        color: theme.cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: finished ? scheme.primary : theme.dividerColor,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  dhikr.text,
                  textAlign: TextAlign.justify,
                  style: GoogleFonts.amiri(
                    fontSize: 21,
                    height: 1.9,
                    color: theme.textTheme.bodyLarge?.color,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        dhikr.source,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.secondary,
                        ),
                      ),
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: finished
                            ? scheme.primary
                            : scheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: finished
                          ? const Icon(
                              Icons.check,
                              size: 18,
                              color: Colors.white,
                            )
                          : Text(
                              ArabicUtils.toArabicDigits(remaining),
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: scheme.primary,
                                fontWeight: FontWeight.w700,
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
    );
  }
}
