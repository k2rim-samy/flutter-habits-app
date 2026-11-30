import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const HabitsApp());
}

String _dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class Habit {
  final String id;
  final String name;
  final String emoji;
  final Set<String> doneDays;

  Habit({
    required this.id,
    required this.name,
    required this.emoji,
    Set<String>? doneDays,
  }) : doneDays = doneDays ?? {};

  bool get doneToday => doneDays.contains(_dayKey(DateTime.now()));

  int get streak {
    int count = 0;
    DateTime day = DateTime.now();
    // لو النهاردة لسه متعملتش، ابدأ من امبارح
    if (!doneToday) day = day.subtract(const Duration(days: 1));
    while (doneDays.contains(_dayKey(day))) {
      count++;
      day = day.subtract(const Duration(days: 1));
    }
    return count;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'emoji': emoji,
        'doneDays': doneDays.toList(),
      };

  factory Habit.fromJson(Map<String, dynamic> json) => Habit(
        id: json['id'] as String,
        name: json['name'] as String,
        emoji: json['emoji'] as String,
        doneDays: Set<String>.from(json['doneDays'] ?? []),
      );
}

class HabitsApp extends StatelessWidget {
  const HabitsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'عاداتي',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const HabitsPage(),
    );
  }
}

class HabitsPage extends StatefulWidget {
  const HabitsPage({super.key});

  @override
  State<HabitsPage> createState() => _HabitsPageState();
}

class _HabitsPageState extends State<HabitsPage> {
  List<Habit> habits = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('habits');
    if (raw != null) {
      final list = jsonDecode(raw) as List;
      habits = list.map((e) => Habit.fromJson(e)).toList();
    } else {
      habits = [
        Habit(id: '1', name: 'اشرب ميه', emoji: '💧'),
        Habit(id: '2', name: 'امشي نص ساعة', emoji: '🚶'),
        Habit(id: '3', name: 'اقرأ 10 صفحات', emoji: '📖'),
      ];
    }
    setState(() => loading = false);
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'habits', jsonEncode(habits.map((h) => h.toJson()).toList()));
  }

  void _toggle(Habit habit) {
    setState(() {
      final today = _dayKey(DateTime.now());
      if (habit.doneDays.contains(today)) {
        habit.doneDays.remove(today);
      } else {
        habit.doneDays.add(today);
      }
    });
    _save();
  }

  void _delete(Habit habit) {
    setState(() => habits.remove(habit));
    _save();
  }

  Future<void> _addHabit() async {
    final nameController = TextEditingController();
    String emoji = '⭐';
    const emojis = ['⭐', '💧', '🏃', '📖', '🧘', '🥗', '😴', '💪', '🎯', '🌙'];

    final result = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('عادة جديدة'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'اسم العادة',
                  hintText: 'مثال: اشرب ميه',
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                children: emojis
                    .map((e) => GestureDetector(
                          onTap: () => setDialogState(() => emoji = e),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: emoji == e
                                  ? Colors.teal.shade100
                                  : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(e,
                                style: const TextStyle(fontSize: 24)),
                          ),
                        ))
                    .toList(),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: () =>
                  Navigator.pop(context, nameController.text.trim()),
              child: const Text('إضافة'),
            ),
          ],
        ),
      ),
    );

    if (result != null && result.isNotEmpty) {
      setState(() {
        habits.add(Habit(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          name: result,
          emoji: emoji,
        ));
      });
      _save();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator()));
    }

    final doneCount = habits.where((h) => h.doneToday).length;
    final progress =
        habits.isEmpty ? 0.0 : doneCount / habits.length;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('عاداتي 🌱'),
          centerTitle: true,
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        'إنجاز النهاردة: $doneCount من ${habits.length}',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        value: progress,
                        minHeight: 10,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: habits.isEmpty
                  ? const Center(child: Text('مفيش عادات لسه، ضيف أول عادة'))
                  : ListView.builder(
                      itemCount: habits.length,
                      itemBuilder: (context, index) {
                        final habit = habits[index];
                        return Card(
                          margin: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 6),
                          child: ListTile(
                            leading: Text(habit.emoji,
                                style: const TextStyle(fontSize: 28)),
                            title: Text(habit.name,
                                style: TextStyle(
                                  fontSize: 17,
                                  decoration: habit.doneToday
                                      ? TextDecoration.lineThrough
                                      : null,
                                )),
                            subtitle: Text(
                                '🔥 سلسلة: ${habit.streak} يوم  •  مجموع: ${habit.doneDays.length} يوم'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Checkbox(
                                  value: habit.doneToday,
                                  onChanged: (_) => _toggle(habit),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () => _delete(habit),
                                ),
                              ],
                            ),
                            onTap: () => _toggle(habit),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _addHabit,
          icon: const Icon(Icons.add),
          label: const Text('عادة جديدة'),
        ),
      ),
    );
  }
}
