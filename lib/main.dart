import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const String supabaseUrl = 'https://supabase.co';
const String supabaseAnonKey = 'ВАШ_КЛЮЧ_SB_PUBLISHABLE';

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
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  String _selectedCity = 'Артём';
  bool _isRegistered = false;
  bool _isLoading = false;

  final List<String> _cities = ['Артём', 'Владивосток', 'Уссурийск', 'Находка'];

  Future<void> _registerUser() async {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();

    if (name.isEmpty || phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введите имя и номер телефона')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await http.post(
        Uri.parse('$supabaseUrl/rest/v1/profiles'),
        headers: {
          'apikey': supabaseAnonKey,
          'Authorization': 'Bearer $supabaseAnonKey',
          'Content-Type': 'application/json',
          'Prefer': 'return=minimal',
        },
        body: jsonEncode({
          'full_name': name,
          'phone': phone,
          'city': _selectedCity,
          'balance': 0,
        }),
      );
    } catch (_) {}

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _isRegistered = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isRegistered) {
      return HomeRoleSwitcher(
        userName: _nameController.text.trim(),
        userPhone: _phoneController.text.trim(),
        userCity: _selectedCity,
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Работа Тут — Вход',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFFFCC00),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                children: [
                  Text(
                    'РАБОТА ТУТ',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      color: Colors.black,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Быстрый заказ услуг и поиск подработки',
                    style: TextStyle(fontSize: 14, color: Colors.black87),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: 'Ваше имя',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'Номер телефона',
                hintText: '+7 (999) 000-00-00',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedCity,
              decoration: InputDecoration(
                labelText: 'Ваш город',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: _cities
                  .map((city) => DropdownMenuItem(value: city, child: Text(city)))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedCity = val);
              },
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: const Color(0xFFFFCC00),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _isLoading ? null : _registerUser,
                child: _isLoading
                    ? const CircularProgressIndicator(color: Color(0xFFFFCC00))
                    : const Text(
                        'ПРОДОЛЖИТЬ',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
class HomeRoleSwitcher extends StatefulWidget {
  final String userName;
  final String userPhone;
  final String userCity;

  const HomeRoleSwitcher({
    super.key,
    required this.userName,
    required this.userPhone,
    required this.userCity,
  });

  @override
  State<HomeRoleSwitcher> createState() => _HomeRoleSwitcherState();
}

class _HomeRoleSwitcherState extends State<HomeRoleSwitcher> {
  int _selectedRoleIndex = 0; // 0 = Заказчик, 1 = Исполнитель
  int _balance = 0;

  void _addBalance(int amount) {
    setState(() {
      _balance += amount;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Баланс пополнен на $amount ₽')),
    );
  }

  void _showTopUpDialog() {
    final TextEditingController amountController = TextEditingController(text: '500');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Пополнение баланса'),
        content: TextField(
          controller: amountController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Сумма (₽)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFCC00),
              foregroundColor: Colors.black,
            ),
            onPressed: () {
              final sum = int.tryParse(amountController.text.trim()) ?? 0;
              Navigator.pop(ctx);
              if (sum > 0) _addBalance(sum);
            },
            child: const Text('Пополнить'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Работа Тут',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            Text(
              '${widget.userCity} • ${widget.userName}',
              style: const TextStyle(fontSize: 12, color: Colors.black87),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: _showTopUpDialog,
            icon: const Icon(Icons.account_balance_wallet, color: Colors.black, size: 18),
            label: Text(
              '$_balance ₽',
              style: const TextStyle(
                color: Colors.black,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: const Color(0xFFFFCC00),
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedRoleIndex = 0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: _selectedRoleIndex == 0 ? Colors.black : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Я ЗАКАЗЧИК',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _selectedRoleIndex == 0
                              ? const Color(0xFFFFCC00)
                              : Colors.black,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedRoleIndex = 1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: _selectedRoleIndex == 1 ? Colors.black : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Я ИСПОЛНИТЕЛЬ',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _selectedRoleIndex == 1
                              ? const Color(0xFFFFCC00)
                              : Colors.black,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _selectedRoleIndex == 0
                ? CustomerOrderScreen(
                    userName: widget.userName,
                    userPhone: widget.userPhone,
                    userCity: widget.userCity,
                  )
                : WorkerOrdersFeedScreen(
                    userName: widget.userName,
                    userPhone: widget.userPhone,
                    userCity: widget.userCity,
                  ),
          ),
        ],
      ),
    );
  }
}
class CustomerOrderScreen extends StatefulWidget {
  final String userName;
  final String userPhone;
  final String userCity;

  const CustomerOrderScreen({
    super.key,
    required this.userName,
    required this.userPhone,
    required this.userCity,
  });

  @override
  State<CustomerOrderScreen> createState() => _CustomerOrderScreenState();
}

class _CustomerOrderScreenState extends State<CustomerOrderScreen> {
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _commentController = TextEditingController();
  String _selectedService = 'Грузчики';
  int _workersCount = 2;
  int _hoursCount = 2;
  String _paymentMethod = 'Наличные';
  bool _isSending = false;

  final List<String> _services = [
    'Грузчики',
    'Грузовик + грузчики',
    'Разнорабочие',
    'Вывоз мусора',
  ];

  int get _calculatedPrice {
    final baseRate = _selectedService == 'Грузовик + грузчики' ? 1200 : 600;
    return baseRate * _workersCount * _hoursCount;
  }

  Future<void> _submitOrder() async {
    final address = _addressController.text.trim();
    if (address.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Укажите адрес подачи')),
      );
      return;
    }

    setState(() => _isSending = true);

    try {
      final response = await http.post(
        Uri.parse('$supabaseUrl/rest/v1/orders'),
        headers: {
          'apikey': supabaseAnonKey,
          'Authorization': 'Bearer $supabaseAnonKey',
          'Content-Type': 'application/json',
          'Prefer': 'return=minimal',
        },
        body: jsonEncode({
          'customer_name': widget.userName,
          'customer_phone': widget.userPhone,
          'city': widget.userCity,
          'service_type': _selectedService,
          'workers_count': _workersCount,
          'hours': _hoursCount,
          'address': address,
          'comment': _commentController.text.trim(),
          'payment_method': _paymentMethod,
          'price': _calculatedPrice,
          'status': 'new',
        }),
      );

      if (!mounted) return;
      setState(() => _isSending = false);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        _addressController.clear();
        _commentController.clear();
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Заказ создан!'),
            content: Text(
              'Услуга: $_selectedService ($_workersCount чел.)\n'
              'Адрес: $address\n'
              'Сумма: $_calculatedPrice ₽ ($_paymentMethod)',
            ),
            actions: [
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFFCC00),
                  foregroundColor: Colors.black,
                ),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Понятно'),
              ),
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ошибка сервера: ${response.statusCode}')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Нет соединения с сервером')),
      );
    }
  }

  Widget _buildPaymentChip(String label) {
    final isSelected = _paymentMethod == label;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: const Color(0xFFFFCC00),
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        color: Colors.black,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      onSelected: (_) => setState(() => _paymentMethod = label),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Выберите услугу',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _services.map((service) {
              final selected = _selectedService == service;
              return ChoiceChip(
                label: Text(service),
                selected: selected,
                selectedColor: const Color(0xFFFFCC00),
                backgroundColor: Colors.white,
                labelStyle: TextStyle(
                  color: Colors.black,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                ),
                onSelected: (_) => setState(() => _selectedService = service),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Количество человек (до 30):', style: TextStyle(fontSize: 15)),
                    Row(
                      children: [
                        IconButton(
                          onPressed: _workersCount > 1
                              ? () => setState(() => _workersCount--)
                              : null,
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text(
                          '$_workersCount',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        IconButton(
                          onPressed: _workersCount < 30
                              ? () => setState(() => _workersCount++)
                              : null,
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                  ],
                ),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Количество часов:', style: TextStyle(fontSize: 15)),
                    Row(
                      children: [
                        IconButton(
                          onPressed: _hoursCount > 1
                              ? () => setState(() => _hoursCount--)
                              : null,
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text(
                          '$_hoursCount ч',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        IconButton(
                          onPressed: _hoursCount < 12
                              ? () => setState(() => _hoursCount++)
                              : null,
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _addressController,
            decoration: InputDecoration(
              labelText: 'Адрес подачи (${widget.userCity})',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _commentController,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: 'Комментарий к заказу (этаж, лифт, груз)',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Способ оплаты',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              _buildPaymentChip('Наличные'),
              _buildPaymentChip('Перевод на карту'),
              _buildPaymentChip('С баланса'),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Итого к оплате:',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
                Text(
                  '$_calculatedPrice ₽',
                  style: const TextStyle(
                    color: Color(0xFFFFCC00),
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 54,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFCC00),
class WorkerOrdersFeedScreen extends StatefulWidget {
  final String userName;
  final String userPhone;
  final String userCity;

  const WorkerOrdersFeedScreen({
    super.key,
    required this.userName,
    required this.userPhone,
    required this.userCity,
  });

  @override
  State<WorkerOrdersFeedScreen> createState() => _WorkerOrdersFeedScreenState();
}

class _WorkerOrdersFeedScreenState extends State<WorkerOrdersFeedScreen> {
  List<dynamic> _orders = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchOrders();
  }

  Future<void> _fetchOrders() async {
    setState(() => _isLoading = true);
    try {
      final response = await http.get(
        Uri.parse('$supabaseUrl/rest/v1/orders?select=*&order=id.desc'),
        headers: {
          'apikey': supabaseAnonKey,
          'Authorization': 'Bearer $supabaseAnonKey',
        },
      );
      if (response.statusCode == 200 && mounted) {
        setState(() {
          _orders = jsonDecode(response.body) as List<dynamic>;
          _isLoading = false;
        });
        return;
      }
    } catch (_) {}

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _acceptOrder(dynamic orderId) async {
    try {
      await http.patch(
        Uri.parse('$supabaseUrl/rest/v1/orders?id=eq.$orderId'),
        headers: {
          'apikey': supabaseAnonKey,
          'Authorization': 'Bearer $supabaseAnonKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'status': 'accepted',
          'worker_name': widget.userName,
          'worker_phone': widget.userPhone,
        }),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Вы откликнулись на заказ!')),
      );
      _fetchOrders();
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Colors.black));
    }

    if (_orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('Активных заказов пока нет', style: TextStyle(fontSize: 16)),
            const SizedBox(height: 12),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFCC00),
                foregroundColor: Colors.black,
              ),
              onPressed: _fetchOrders,
              child: const Text('Обновить список'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchOrders,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _orders.length,
        itemBuilder: (context, index) {
          final item = _orders[index] as Map<String, dynamic>;
          final status = item['status']?.toString() ?? 'new';
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            color: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${item['service_type'] ?? 'Услуга'} (${item['workers_count'] ?? 1} чел.)',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      Text(
                        '${item['price'] ?? 0} ₽',
                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text('Адрес: ${item['city'] ?? ''}, ${item['address'] ?? ''}'),
                  Text('Время: ${item['hours'] ?? 1} ч • Оплата: ${item['payment_method'] ?? ''}'),
                  if ((item['comment'] ?? '').toString().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'Комментарий: ${item['comment']}',
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: status == 'new'
                            ? const Color(0xFFFFCC00)
                            : Colors.grey.shade300,
                        foregroundColor: Colors.black,
                      ),
                      onPressed: status == 'new' ? () => _acceptOrder(item['id']) : null,
                      child: Text(
                        status == 'new' ? 'ВЗЯТЬ ЗАКАЗ' : 'ЗАКАЗ В РАБОТЕ',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}
