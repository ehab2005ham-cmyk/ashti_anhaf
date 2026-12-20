import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AshtiAnhafApp());
}

class AshtiAnhafApp extends StatelessWidget {
  const AshtiAnhafApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'اشتي أنحف',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0B7968)),
        useMaterial3: true,
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: HomePlanScreen(),
      ),
    );
  }
}

class HomePlanScreen extends StatefulWidget {
  const HomePlanScreen({super.key});

  @override
  State<HomePlanScreen> createState() => _HomePlanScreenState();
}

class _HomePlanScreenState extends State<HomePlanScreen> {
  Map<String, dynamic>? _planData;
  final Set<String> _checkedMeals = {};
  double? _currentWeight;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDefaultPlan();
  }

  Future<void> _loadDefaultPlan() async {
    try {
      final raw = await rootBundle.loadString('assets/default_plan.json');
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      setState(() {
        _planData = decoded;
      });
    } catch (e) {
      setState(() {
        _error = 'تعذر تحميل الخطة: $e';
      });
    }
  }

  Future<void> _editWeightDialog() async {
    final controller = TextEditingController(
      text: _currentWeight != null ? _currentWeight!.toStringAsFixed(1) : '',
    );
    final result = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تحديث الوزن (كجم)'),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(hintText: 'مثال: 78.5'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              final value = double.tryParse(controller.text.replaceAll(',', '.'));
              Navigator.pop(context, value);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (result != null) {
      setState(() => _currentWeight = result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final day1 = _planData?['day_1'] as Map<String, dynamic>?;
    final meals = (day1?['meals'] as List<dynamic>?) ?? [];
    final target = _planData?['target_calories_kcal'] as Map<String, dynamic>?;
    final minKcal = target?['min'] ?? 1800;
    final maxKcal = target?['max'] ?? 1900;

    int completedKcal = 0;
    for (final m in meals) {
      final meal = m as Map<String, dynamic>;
      final id = meal['id']?.toString() ?? '';
      if (_checkedMeals.contains(id)) {
        completedKcal += (meal['calories'] as num?)?.toInt() ?? 0;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('اشتي أنحف'),
        actions: [
          IconButton(
            onPressed: _editWeightDialog,
            icon: const Icon(Icons.monitor_weight_outlined),
            tooltip: 'تحديث الوزن',
          ),
        ],
      ),
      body: _error != null
          ? Center(child: Text(_error!))
          : _planData == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'الهدف اليومي: $minKcal - $maxKcal سعرة',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 6),
                            Text('المحسوب اليوم: $completedKcal سعرة'),
                            if (_currentWeight != null)
                              Text('الوزن الحالي: ${_currentWeight!.toStringAsFixed(1)} كجم'),
                            const SizedBox(height: 8),
                            const Text(
                              'ملاحظة: بدون بيض مسلوق • فلافل اختيارية • مناسب للطلاب',
                              style: TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...meals.map((m) {
                      final meal = m as Map<String, dynamic>;
                      final id = meal['id']?.toString() ?? '';
                      final title = meal['title_ar']?.toString() ?? '';
                      final kcal = meal['calories']?.toString() ?? '0';
                      final notes = meal['notes_ar']?.toString() ?? '';
                      final items = ((meal['items'] as List<dynamic>?) ?? [])
                          .map((e) => e.toString())
                          .toList();
                      final checked = _checkedMeals.contains(id);

                      return Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: CheckboxListTile(
                          value: checked,
                          onChanged: (val) {
                            setState(() {
                              if (val == true) {
                                _checkedMeals.add(id);
                              } else {
                                _checkedMeals.remove(id);
                              }
                            });
                          },
                          title: Text('$title ($kcal سعرة)'),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (items.isNotEmpty) Text(items.join(' • ')),
                              if (notes.isNotEmpty)
                                Text(
                                  notes,
                                  style: const TextStyle(fontSize: 12),
                                ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ),
    );
  }
}
