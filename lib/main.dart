import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const String sbUrl = 'https://supabase.co';
const String sbKey = 'sb_publishable_qBQ4m2v9X7KLe3pN6txlyZ_primorye_anon_key';

void main() => runApp(const RabotaTutMobileApp());

class RabotaTutMobileApp extends StatelessWidget {
  const RabotaTutMobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Работа Тут',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFFFFCC00),
        scaffoldBackgroundColor: const Color(0xFFFFF6F8),
      ),
      home: const HomeRoleSwitcher(),
    );
  }
}

class HomeRoleSwitcher extends StatefulWidget {
  const HomeRoleSwitcher({super.key});

  @override
  State<HomeRoleSwitcher> createState() => _HomeRoleSwitcherState();
}

class _HomeRoleSwitcherState extends State<HomeRoleSwitcher> {
  bool _isWorkerMode = false;
  bool _loading = false;
  String _selectedCity = 'Артём';
  int _workersNeeded = 2;

  final List<String> _cities = [
    'Артём',
    'Владивосток',
    'Уссурийск',
    'Находка',
    'Большой Камень',
  ];

  final _addressCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  List<Map<String, dynamic>> _orders = [];

  Map<String, String> get _headers => {
        'apikey': sbKey,
        'Authorization': 'Bearer $sbKey',
        'Content-Type': 'application/json',
        'Prefer': 'return=representation',
      };

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() => _loading = true);
    try {
      final uri = Uri.parse(
        '$sbUrl/rest/v1/orders?status=eq.active&order=created_at.desc',
      );
      final res = await http.get(uri, headers: _headers);
      if (res.statusCode == 200) {
        final List data = jsonDecode(res.body);
        setState(() => _orders = data.cast<Map<String, dynamic>>());
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createOrder() async {
    if (_addressCtrl.text.trim().isEmpty || _phoneCtrl.text.trim().isEmpty) {
      _msg('Укажите адрес и телефон');
      return;
    }

    setState(() => _loading = true);
    final payload = {
      'city': _selectedCity,
      'address': _addressCtrl.text.trim(),
      'description': _descCtrl.text.trim(),
      'phone': _phoneCtrl.text.trim(),
      'workers_needed': _workersNeeded,
      'workers_joined': 0,
      'status': 'active',
    };

    try {
      final res = await http.post(
        Uri.parse('$sbUrl/rest/v1/orders'),
        headers: _headers,
        body: jsonEncode(payload),
      );
      if (res.statusCode == 201 || res.statusCode == 200) {
        _addressCtrl.clear();
        _descCtrl.clear();
        _msg('Заявка создана! Требуется человек: $_workersNeeded');
        await _loadOrders();
      } else {
        setState(() {
          _orders.insert(0, {'id': DateTime.now().millisecondsSinceEpoch, ...payload});
        });
        _msg('Заявка добавлена локально (проверьте URL Supabase)');
      }
    } catch (_) {
      setState(() {
        _orders.insert(0, {'id': DateTime.now().millisecondsSinceEpoch, ...payload});
      });
      _msg('Заявка добавлена локально');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _acceptOrder(Map<String, dynamic> order) async {
    final int needed = (order['workers_needed'] ?? 1) as int;
    final int joined = ((order['workers_joined'] ?? 0) as int) + 1;
    final bool isClosed = joined >= needed;
    final String newStatus = isClosed ? 'closed' : 'active';

    setState(() {
      if (isClosed) {
        _orders.removeWhere((o) => o['id'] == order['id']);
      } else {
        order['workers_joined'] = joined;
      }
    });

    _msg(isClosed
        ? 'Набрано $joined из $needed чел. Заявка автоматически закрыта!'
        : 'Вы откликнулись ($joined из $needed чел.)');

    try {
      await http.patch(
        Uri.parse('$sbUrl/rest/v1/orders?id=eq.${order['id']}'),
        headers: _headers,
        body: jsonEncode({'workers_joined': joined, 'status': newStatus}),
      );
    } catch (_) {}
  }

  void _msg(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Работа Тут', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ChoiceChip(
              label: Text(_isWorkerMode ? 'Я исполнитель' : 'Я заказчик'),
              selected: _isWorkerMode,
              onSelected: (v) => setState(() => _isWorkerMode = v),
            ),
          ),
        ],
      ),
      body: _isWorkerMode ? _buildWorkerView() : _buildCustomerView(),
    );
  }

  Widget _buildCustomerView() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        DropdownButtonFormField<String>(
          value: _selectedCity,
          decoration: const InputDecoration(labelText: 'Город', border: OutlineInputBorder()),
          items: _cities.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
          onChanged: (v) => setState(() => _selectedCity = v!),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _addressCtrl,
          decoration: const InputDecoration(labelText: 'Адрес подачи', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _descCtrl,
          decoration: const InputDecoration(labelText: 'Что нужно сделать', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _phoneCtrl,
          keyboardType: TextInputType.phone,
          decoration: const InputDecoration(labelText: 'Телефон заказчика', border: OutlineInputBorder()),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Количество грузчиков (до 30):', style: TextStyle(fontWeight: FontWeight.w600)),
            Text('$_workersNeeded чел.', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        Slider(
          value: _workersNeeded.toDouble(),
          min: 1,
          max: 30,
          divisions: 29,
          label: '$_workersNeeded',
          onChanged: (v) => setState(() => _workersNeeded = v.round()),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _loading ? null : _createOrder,
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Text('Создать заявку', style: TextStyle(fontSize: 16)),
          ),
        ),
      ],
    );
  }

  Widget _buildWorkerView() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Активных заявок пока нет'),
            const SizedBox(height: 8),
            OutlinedButton(onPressed: _loadOrders, child: const Text('Обновить')),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadOrders,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _orders.length,
        itemBuilder: (_, i) {
          final o = _orders[i];
          final joined = o['workers_joined'] ?? 0;
          final needed = o['workers_needed'] ?? 1;
          return Card(
            child: ListTile(
              title: Text('${o['city']} — ${o['address']}'),
              subtitle: Text('${o['description'] ?? ''}\nНабрано: $joined из $needed чел.'),
              isThreeLine: true,
              trailing: FilledButton(
                onPressed: () => _acceptOrder(o),
                child: const Text('Взять'),
              ),
            ),
          );
        },
      ),
    );
  }
}
