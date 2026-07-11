import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../constants/app_colors.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final supabase = Supabase.instance.client;

  List history = [];

  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadHistory();
  }

  Future<void> loadHistory() async {
    final data = await supabase
        .from('history')
        .select()
        .order('created_at', ascending: false);

    setState(() {
      history = data;
      loading = false;
    });
  }

  IconData getIcon(String event) {
    switch (event) {
      case "CONNECT":
        return Icons.check_circle;

      case "DISCONNECT":
        return Icons.cancel;

      case "REPORT_CREATED":
        return Icons.flood;

      case "DRONE_CREATED":
        return Icons.add_circle;

      case "DRONE_DELETED":
        return Icons.delete;

      default:
        return Icons.history;
    }
  }

  Color getColor(String event) {
    switch (event) {
      case "CONNECT":
        return Colors.green;

      case "DISCONNECT":
        return Colors.red;

      case "REPORT_CREATED":
        return Colors.blue;

      case "DRONE_CREATED":
        return Colors.orange;

      case "DRONE_DELETED":
        return Colors.grey;

      default:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,

      appBar: AppBar(
        title: const Text("History"),
        backgroundColor: Colors.white,
      ),

      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.separated(
              padding: const EdgeInsets.all(20),

              itemCount: history.length,

              separatorBuilder: (_, __) => const SizedBox(height: 12),

              itemBuilder: (context, index) {
                final item = history[index];

                return Card(
                  elevation: 2,

                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),

                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: getColor(
                        item['event_type'],
                      ).withOpacity(.15),
                      child: Icon(
                        getIcon(item['event_type']),
                        color: getColor(item['event_type']),
                      ),
                    ),

                    title: Text(
                      item['title'],
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),

                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),

                        Text(item['description'] ?? ""),

                        const SizedBox(height: 6),

                        Text(
                          item['created_at'],
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
