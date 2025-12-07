import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:intl/intl.dart';

class ClosingDayManager {
  final supabase = Supabase.instance.client;
  
  Future<List<Map<String, dynamic>>> fetchClosingDays() async {
  try {
    final today = DateTime.now();
    final todayString = DateFormat('yyyy-MM-dd').format(
      DateTime(today.year, today.month, today.day),
    );
    
    final response = await supabase
        .from('day_close')
        .select('id, date, description')
        .gte('date', todayString)
        .order('date', ascending: true);

    return List<Map<String, dynamic>>.from(response);
  } catch (e) {
    throw Exception('Error fetching closing days: $e');
  }
}

  bool isDateClosed(List<Map<String, dynamic>> closingDays, DateTime date) {
    final dateString = DateFormat('yyyy-MM-dd').format(date);
    return closingDays.any((closingDay) => closingDay['date'] == dateString);
  }

  String getClosingReason(List<Map<String, dynamic>> closingDays, DateTime date) {
    final dateString = DateFormat('yyyy-MM-dd').format(date);
    final closingDay = closingDays.firstWhere(
      (day) => day['date'] == dateString,
      orElse: () => {'description': 'Clinic Closed'},
    );
    return closingDay['description'] ?? 'Clinic Closed';
  }

  Future<void> addClosingDay(DateTime date, String description) async {
    try {
      final dateString = DateFormat('yyyy-MM-dd').format(date);

      await supabase.from('day_close').insert({
        'date': dateString,
        'description': description,
      });
    } catch (e) {
      throw Exception('Error adding closing day: $e');
    }
  }

  Future<void> deleteClosingDay(int id) async {
    try {
      await supabase.from('day_close').delete().eq('id', id);
    } catch (e) {
      throw Exception('Error deleting closing day: $e');
    }
  }
}

class ClosingDayNoticeCard extends StatelessWidget {
  final List<Map<String, dynamic>> closingDays;
  final VoidCallback onViewMore;

  const ClosingDayNoticeCard({
    Key? key,
    required this.closingDays,
    required this.onViewMore,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (closingDays.isEmpty) return const SizedBox.shrink();

    final displayCount = closingDays.length > 3 ? 3 : closingDays.length;
    final hasMore = closingDays.length > 3;

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        //border: Border.all(color: const Color(0xFFFFB74D), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
             Container(
  padding: const EdgeInsets.all(8),
  decoration: BoxDecoration(
    color: const Color(0xFFB60825).withOpacity(0.1),
    borderRadius: BorderRadius.circular(8),
  ),
  child: const Icon(
    Icons.event_busy,
    color: Color(0xFFB60825),
    size: 20,
  ),
),
              const SizedBox(width: 12),
              const Text(
                'Upcoming Clinic Closures',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2D3748),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...closingDays.take(displayCount).map(
                (day) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.circle,
                        size: 6,
                        color: Color(0xFFB60825),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            style: const TextStyle(
                              fontSize: 14,
                              color: Color(0xFF4A5568),
                            ),
                            children: [
                              TextSpan(
                                text: DateFormat('MMM d, yyyy').format(
                                  DateTime.parse(day['date']),
                                ),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF2D3748),
                                ),
                              ),
                              const TextSpan(text: ' - '),
                              TextSpan(text: day['description']),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          if (hasMore) ...[
            const SizedBox(height: 8),
            Center(
              child: TextButton.icon(
  onPressed: onViewMore,
  icon: const Icon(Icons.expand_more, size: 18),
  label: const Text(
    'View more',
    style: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
    ),
  ),
  style: TextButton.styleFrom(
    foregroundColor: const Color(0xFFB60825),
    padding: const EdgeInsets.symmetric(
      horizontal: 16,
      vertical: 8,
    ),
  ),
),
            ),
          ],
        ],
      ),
    );
  }
}

class ViewAllClosingDaysDialog extends StatefulWidget {
  final List<Map<String, dynamic>> closingDays;
  final Function(int) onDelete;

  const ViewAllClosingDaysDialog({
    Key? key,
    required this.closingDays,
    required this.onDelete,
  }) : super(key: key);

  @override
  State<ViewAllClosingDaysDialog> createState() => _ViewAllClosingDaysDialogState();
}

class _ViewAllClosingDaysDialogState extends State<ViewAllClosingDaysDialog> {
  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        width: 600,
        constraints: const BoxConstraints(maxHeight: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
                border: Border(
                  bottom: BorderSide(
                    color: Colors.grey.withOpacity(0.2),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Container(
  padding: const EdgeInsets.all(8),
  decoration: BoxDecoration(
    color: const Color(0xFFB60825).withOpacity(0.1),
    borderRadius: BorderRadius.circular(8),
  ),
  child: const Icon(
    Icons.event_busy,
    color: Color(0xFFB60825),
    size: 24,
  ),
),
                  const SizedBox(width: 12),
                  const Text(
                    'All Upcoming Clinic Closures',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2D3748),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.grey.withOpacity(0.1),
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: Container(
                color: Colors.white,
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(24),
                  itemCount: widget.closingDays.length,
                  itemBuilder: (context, index) {
                  final day = widget.closingDays[index];
                  return Container(
  margin: const EdgeInsets.only(bottom: 12),
  padding: const EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(12),
    border: Border.all(
      color: Colors.grey.withOpacity(0.2),
    ),
  ),
  child: Row(
    children: [
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFB60825).withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(
          Icons.calendar_today,
          color: Color(0xFFB60825),
          size: 20,
        ),
      ),
                        const SizedBox(width: 16),

  Expanded(
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        flex: 2,
        child: Text(
          DateFormat('MMMM d, yyyy').format(
            DateTime.parse(day['date']),
          ),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Color(0xFF2D3748),
          ),
        ),
      ),
      const SizedBox(width: 16),
      Expanded(
        flex: 3,
        child: Text(
          day['description'],
          style: const TextStyle(
            fontSize: 14,
            color: Color(0xFF718096),
          ),
        ),
      ),
    ],
  ),
),
                      ],
                    ),
                  );
                },
              ),
            ),
            )
          ],
        ),
      ),
    );
  }
}

class AddClosingDayDialog extends StatefulWidget {
  final Function(DateTime, String) onAdd;

  const AddClosingDayDialog({
    Key? key,
    required this.onAdd,
  }) : super(key: key);

  @override
  State<AddClosingDayDialog> createState() => _AddClosingDayDialogState();
}

class _AddClosingDayDialogState extends State<AddClosingDayDialog> {
  final formKey = GlobalKey<FormState>();
  DateTime? selectedDate;
  final descriptionController = TextEditingController();

  @override
  void dispose() {
    descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Container(
        width: 500,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFB60825).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.event_busy,
                    color: Color(0xFFB60825),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Add Closing Day',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D3748),
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.grey.withOpacity(0.1),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Form(
              key: formKey,
              child: Column(
                children: [
                  TextFormField(
                    decoration: InputDecoration(
                      labelText: 'Closing Date',
                      hintText: 'Select a date',
                      prefixIcon: const Icon(Icons.calendar_today),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Colors.grey.withOpacity(0.05),
                    ),
                    readOnly: true,
                    onTap: () async {
                      final DateTime? picked = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(
                          const Duration(days: 365),
                        ),
                        builder: (context, child) {
                          return Theme(
                            data: Theme.of(context).copyWith(
                              colorScheme: const ColorScheme.light(
                                primary: Color(0xFFB60825),
                              ),
                            ),
                            child: child!,
                          );
                        },
                      );
                      if (picked != null) {
                        setState(() {
                          selectedDate = picked;
                        });
                      }
                    },
                    controller: TextEditingController(
                      text: selectedDate != null
                          ? DateFormat('MMMM d, yyyy').format(selectedDate!)
                          : '',
                    ),
                    validator: (value) {
                      if (selectedDate == null) {
                        return 'Please select a date';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: descriptionController,
                    decoration: InputDecoration(
                      labelText: 'Description',
                      hintText: 'e.g., Christmas Day, New Year, etc.',
                      prefixIcon: const Icon(Icons.description),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      filled: true,
                      fillColor: Colors.grey.withOpacity(0.05),
                    ),
                    maxLines: 3,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter a description';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: () async {
                    if (formKey.currentState!.validate()) {
                      widget.onAdd(selectedDate!, descriptionController.text);
                      Navigator.of(context).pop();
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFB60825),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('Add Closing Day'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}