import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const String supabaseUrl = 'https://supabase.co';
const String supabaseAnonKey = 'sb_publishable_9Y3IES6sn7s1onvGikCaNg_hsISZNc1';

void main() {
  runApp(const RabotaTutMobileApp());
}

class RabotaTutMobileApp extends StatelessWidget {
  const RabotaTutMobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Работа Тут',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFFCC00),
          primary: const Color(0xFFFFCC00),
        ),
        scaffoldBackgroundColor: const Color(0xFFF6F6F6),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFFFCC00),
          foregroundColor: Colors.black,
          elevation: 0,
        ),
      ),
      home: const MainShellScreen(),
    );
  }
}

class SupabaseApi {
  static Map<String, String> get headers => {
        'apikey': supabaseAnonKey,
        'Authorization': 'Bearer $supabaseAnonKey',
        'Content-Type': 'application/json',
        'Prefer': 'return=representation',
      };

  static Future<List<dynamic>> getTable(String path) async {
    final res = await http.get(Uri.parse('$supabaseUrl/rest/v1/$path'), headers: headers);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return jsonDecode(res.body) as List<dynamic>;
    }
    return [];
  }

  static Future<bool> insertRow(String table, Map<String, dynamic> data) async {
    final res = await http.post(
      Uri.parse('$supabaseUrl/rest/v1/$table'),
      headers: headers,
      body: jsonEncode(data),
    );
    return res.statusCode >= 200 && res.statusCode < 300;
  }

  static Future<bool> updateRow(String table, String id, Map<String, dynamic> data) async {
    final res = await http.patch(
      Uri.parse('$supabaseUrl/rest/v1/$table?id=eq.$id'),
      headers: headers,
      body: jsonEncode(data),
    );
    return res.statusCode >= 200 && res.statusCode < 300;
  }
}

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  bool isWorkerMode = false;
  bool loading = true;
  List<Map<String, dynamic>> services = [];
  List<Map<String, dynamic>> machinery = [];
  List<Map<String, dynamic>> taxiLines = [];
  List<Map<String, dynamic>> openOrders = [];

  @override
  void initState() {
    super.initState();
    loadAllData();
  }

  Future<void> loadAllData() async {
    setState(() => loading = true);
    final srv = await SupabaseApi.getTable('services?is_active=eq.true&order=sort_order.asc');
    final mach = await SupabaseApi.getTable('machinery_types?is_active=eq.true&order=sort_order.asc');
    final taxi = await SupabaseApi.getTable('taxi_lines?is_active=eq.true&order=sort_order.asc');
    final ord = await SupabaseApi.getTable('orders?status=eq.open&order=created_at.desc');

    setState(() {
      services = srv.cast<Map<String, dynamic>>();
      machinery = mach.cast<Map<String, dynamic>>();
      taxiLines = taxi.cast<Map<String, dynamic>>();
      openOrders = ord.cast<Map<String, dynamic>>();
      loading = false;
    });
  }
  IconData _getServiceIcon(String id) {
    switch (id) {
      case 'loaders':
        return Icons.fitness_center;
      case 'handymen':
        return Icons.handyman;
      case 'cleaning':
        return Icons.cleaning_services;
      case 'master_hour':
        return Icons.build;
      case 'electrician':
        return Icons.bolt;
      case 'plumber':
        return Icons.plumbing;
      case 'furniture':
        return Icons.chair;
      case 'internet_master':
        return Icons.wifi;
      case 'taxi':
        return Icons.local_taxi;
      case 'courier':
        return Icons.delivery_dining;
      case 'special_machinery':
        return Icons.agriculture;
      case 'road_help':
        return Icons.car_repair;
      case 'renovation':
        return Icons.format_paint;
      case 'demolition':
        return Icons.hardware;
      case 'car_rent':
        return Icons.directions_car;
      case 'real_estate':
        return Icons.apartment;
      case 'nanny':
        return Icons.child_friendly;
      default:
        return Icons.work_outline;
    }
  }

  void _openServiceFlow(Map<String, dynamic> service) {
    final id = service['id'] as String;
    if (id == 'special_machinery') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MachineryCatalogScreen(
            machinery: machinery,
            onOrderCreated: loadAllData,
          ),
        ),
      );
      return;
    }

    if (id == 'taxi' && isWorkerMode) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TaxiDriverLinesScreen(
            taxiLines: taxiLines,
            orders: openOrders.where((o) => o['service_id'] == 'taxi').toList(),
            onRefresh: loadAllData,
          ),
        ),
      );
      return;
    }

    if (isWorkerMode) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => WorkerOrdersListScreen(
            service: service,
            orders: openOrders.where((o) => o['service_id'] == id).toList(),
            onRefresh: loadAllData,
          ),
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CreateOrderScreen(
            service: service,
            taxiLines: id == 'taxi' ? taxiLines : null,
            onOrderCreated: loadAllData,
          ),
        ),
      );
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Работа Тут', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: loadAllData),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ChoiceChip(
              label: Text(
                isWorkerMode ? 'Я Исполнитель' : 'Я Заказчик',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              selected: isWorkerMode,
              selectedColor: Colors.black,
              labelStyle: TextStyle(color: isWorkerMode ? Colors.white : Colors.black),
              onSelected: (val) => setState(() => isWorkerMode = val),
            ),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: loadAllData,
              child: GridView.builder(
                padding: const EdgeInsets.all(12),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.25,
                ),
                itemCount: services.length,
                itemBuilder: (context, index) {
                  final srv = services[index];
                  final id = srv['id'] as String;
                  final count = openOrders.where((o) => o['service_id'] == id).length;

                  return InkWell(
                    onTap: () => _openServiceFlow(srv),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              CircleAvatar(
                                radius: 24,
                                backgroundColor: const Color(0xFFFFCC00).withOpacity(0.25),
                                child: Icon(_getServiceIcon(id), color: Colors.black87, size: 26),
                              ),
                              if (isWorkerMode && count > 0)
                                Positioned(
                                  right: -6,
                                  top: -6,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.red,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '$count',
                                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            srv['title'] ?? '',
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'от ${srv['base_price']} ${srv['price_unit']}',
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
class MachineryCatalogScreen extends StatelessWidget {
  final List<Map<String, dynamic>> machinery;
  final VoidCallback onOrderCreated;

  const MachineryCatalogScreen({
    super.key,
    required this.machinery,
    required this.onOrderCreated,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Каталог спецтехники')),
      body: GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.25,
        ),
        itemCount: machinery.length,
        itemBuilder: (context, index) {
          final item = machinery[index];
          return InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CreateOrderScreen(
                    service: {
                      'id': 'special_machinery',
                      'title': item['title'],
                      'base_price': item['base_price'],
                      'price_unit': '₽/час',
                      'max_workers': 10,
                    },
                    subCategory: item['title'],
                    onOrderCreated: onOrderCreated,
                  ),
                ),
              );
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.local_shipping, size: 32, color: Colors.black87),
                  const SizedBox(height: 8),
                  Text(
                    item['title'] ?? '',
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'от ${item['base_price']} ₽/час',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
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

class TaxiDriverLinesScreen extends StatefulWidget {
  final List<Map<String, dynamic>> taxiLines;
  final List<Map<String, dynamic>> orders;
  final VoidCallback onRefresh;

  const TaxiDriverLinesScreen({
    super.key,
    required this.taxiLines,
    required this.orders,
    required this.onRefresh,
  });

  @override
  State<TaxiDriverLinesScreen> createState() => _TaxiDriverLinesScreenState();
}

class _TaxiDriverLinesScreenState extends State<TaxiDriverLinesScreen> {
  bool onLine = true;
  bool hideEmpty = false;

  @override
  Widget build(BuildContext context) {
    final visibleLines = hideEmpty
        ? widget.taxiLines.where((l) {
            final c = widget.orders.where((o) => o['taxi_line_id'] == l['id']).length;
            return c > 0;
          }).toList()
        : widget.taxiLines;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E1E1E),
        foregroundColor: Colors.white,
        title: const Text('Артём • Своё такси', style: TextStyle(fontSize: 16)),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: onLine ? Colors.green : Colors.grey.shade700,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
              ),
              onPressed: () => setState(() => onLine = !onLine),
              child: Text(onLine ? 'НА ЛИНИИ' : 'НЕ НА ЛИНИИ', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: const Color(0xFFF2F2F2),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Заказы', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                IconButton(
                  icon: Icon(hideEmpty ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => hideEmpty = !hideEmpty),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              itemCount: visibleLines.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final line = visibleLines[index];
                final lineId = line['id'] as String;
                final isPriority = line['is_priority'] == true;
                final lineOrders = lineId == 'nearest'
                    ? widget.orders
                    : widget.orders.where((o) => o['taxi_line_id'] == lineId).toList();

                return InkWell(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => WorkerOrdersListScreen(
                          service: {'id': 'taxi', 'title': line['title']},
                          orders: lineOrders,
                          onRefresh: widget.onRefresh,
                        ),
                      ),
                    );
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(
                          color: lineOrders.isNotEmpty ? Colors.green : Colors.transparent,
                          width: 5,
                        ),
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    child: Row(
                      children: [
                        if (isPriority) ...[
                          const Icon(Icons.bolt, color: Colors.orange, size: 22),
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                          child: Text(
                            line['title'] ?? '',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                          ),
                        ),
                        if (lineOrders.isNotEmpty)
                          Text(
                            '${lineOrders.length}',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
class CreateOrderScreen extends StatefulWidget {
  final Map<String, dynamic> service;
  final String? subCategory;
  final List<Map<String, dynamic>>? taxiLines;
  final VoidCallback onOrderCreated;

  const CreateOrderScreen({
    super.key,
    required this.service,
    this.subCategory,
    this.taxiLines,
    required this.onOrderCreated,
  });

  @override
  State<CreateOrderScreen> createState() => _CreateOrderScreenState();
}

class _CreateOrderScreenState extends State<CreateOrderScreen> {
  final addressFromCtrl = TextEditingController();
  final addressToCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final descCtrl = TextEditingController();
  int workersCount = 1;
  String paymentMethod = 'cash';
  String? selectedTaxiLine = 'nearest';
  bool submitting = false;

  Future<void> _submitOrder() async {
    if (addressFromCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Укажите адрес подачи')));
      return;
    }
    setState(() => submitting = true);
    final basePrice = (widget.service['base_price'] ?? 1000) as num;
    final totalPrice = basePrice * workersCount;

    final ok = await SupabaseApi.insertRow('orders', {
      'service_id': widget.service['id'],
      'sub_category': widget.subCategory,
      'taxi_line_id': widget.service['id'] == 'taxi' ? selectedTaxiLine : null,
      'client_phone': phoneCtrl.text.trim(),
      'address_from': addressFromCtrl.text.trim(),
      'address_to': addressToCtrl.text.trim(),
      'description': descCtrl.text.trim(),
      'payment_method': paymentMethod,
      'price': totalPrice,
      'required_workers': workersCount,
      'assigned_workers': 0,
      'status': 'open',
    });

    setState(() => submitting = false);
    if (ok && mounted) {
      widget.onOrderCreated();
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Заявка успешно создана!')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxWorkers = (widget.service['max_workers'] ?? 1) as int;
    final basePrice = (widget.service['base_price'] ?? 1000) as num;

    return Scaffold(
      appBar: AppBar(title: Text(widget.service['title'] ?? 'Оформление заказа')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (widget.taxiLines != null) ...[
            const Text('Выберите тариф / направление:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: selectedTaxiLine,
              items: widget.taxiLines!
                  .map((l) => DropdownMenuItem(value: l['id'] as String, child: Text(l['title'] as String)))
                  .toList(),
              onChanged: (v) => setState(() => selectedTaxiLine = v),
              decoration: const InputDecoration(border: OutlineInputBorder(), filled: true, fillColor: Colors.white),
            ),
            const SizedBox(height: 16),
          ],
          TextField(
            controller: addressFromCtrl,
            decoration: const InputDecoration(
              labelText: 'Адрес подачи (г. Артём, улица, дом)',
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: addressToCtrl,
            decoration: const InputDecoration(
              labelText: 'Куда (если требуется)',
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Ваш телефон для связи',
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: descCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Комментарий / список покупок / детали задачи',
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
            ),
          ),
          if (maxWorkers > 1) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Количество человек/ед.: $workersCount (до $maxWorkers)', style: const TextStyle(fontWeight: FontWeight.bold)),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: workersCount > 1 ? () => setState(() => workersCount--) : null,
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: workersCount < maxWorkers ? () => setState(() => workersCount++) : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          const Text('Способ оплаты:', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'cash', label: Text('Наличные')),
              ButtonSegment(value: 'card', label: Text('Перевод')),
              ButtonSegment(value: 'bank_transfer', label: Text('Безнал')),
            ],
            selected: {paymentMethod},
            onSelectionChanged: (s) => setState(() => paymentMethod = s.first),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFFCC00), foregroundColor: Colors.black),
              onPressed: submitting ? null : _submitOrder,
              child: Text(
                submitting ? 'Отправка...' : 'ОФОРМИТЬ ЗАКАЗ • ${basePrice * workersCount} ₽',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
class WorkerOrdersListScreen extends StatelessWidget {
  final Map<String, dynamic> service;
  final List<Map<String, dynamic>> orders;
  final VoidCallback onRefresh;

  const WorkerOrdersListScreen({
    super.key,
    required this.service,
    required this.orders,
    required this.onRefresh,
  });

  Future<void> _takeOrder(BuildContext context, Map<String, dynamic> order, int addCount) async {
    final current = (order['assigned_workers'] ?? 0) as int;
    final requiredCount = (order['required_workers'] ?? 1) as int;
    final nextCount = (current + addCount) > requiredCount ? requiredCount : (current + addCount);

    final ok = await SupabaseApi.updateRow('orders', order['id'] as String, {
      'assigned_workers': nextCount,
    });

    if (ok && context.mounted) {
      onRefresh();
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Вы приняли заказ (+$addCount чел.). Набрано $nextCount из $requiredCount')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Заявки: ${service['title']}')),
      body: orders.isEmpty
          ? const Center(child: Text('Активных заявок в этой категории пока нет'))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final o = orders[index];
                final req = (o['required_workers'] ?? 1) as int;
                final ass = (o['assigned_workers'] ?? 0) as int;
                final remain = req - ass;

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                o['sub_category'] ?? service['title'] ?? '',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                            ),
                            Text('${o['price']} ₽', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.green)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text('Откуда: ${o['address_from']}'),
                        if ((o['address_to'] ?? '').toString().isNotEmpty) Text('Куда: ${o['address_to']}'),
                        if ((o['description'] ?? '').toString().isNotEmpty) Text('Задача: ${o['description']}'),
                        if (req > 1)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text('Набрано: $ass из $req чел.', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.deepOrange)),
                          ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: [
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFFCC00), foregroundColor: Colors.black),
                              onPressed: () => _takeOrder(context, o, 1),
                              child: const Text('Взять за себя'),
                            ),
                            if (remain >= 2)
                              OutlinedButton(
                                onPressed: () => _takeOrder(context, o, 2),
                                child: const Text('+1 друг'),
                              ),
                            if (remain >= 3)
                              OutlinedButton(
                                onPressed: () => _takeOrder(context, o, 3),
                                child: const Text('+2 друга'),
                              ),
                          ],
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
