import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const String sbUrl = 'https://' 'irwfyswmawiamejmisjg.supabase.co';
const String sbKey = 'sb_publishable_9Y3IES6sn7s1onvGikCaNg_hsISZNc1';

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
  bool _isRegistered = false;
  String _userName = '';
  String _userPhone = '';
  String _selectedCity = 'Артем';

  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  final List<String> _cities = [
    'Артем',
    'Владивосток',
    'Уссурийск',
    'Находка',
    'Большой Камень',
    'Арсеньев',
    'Спасск-Дальний',
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  void _completeRegistration() {
    if (_nameCtrl.text.trim().isEmpty || _phoneCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введите имя и номер телефона')),
      );
      return;
    }
    setState(() {
      _userName = _nameCtrl.text.trim();
      _userPhone = _phoneCtrl.text.trim();
      _isRegistered = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isRegistered) {
      return HomeRoleSwitcher(
        userName: _userName,
        userPhone: _userPhone,
        initialCity: _selectedCity,
        cities: _cities,
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFCC00),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.black, width: 3),
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'РТ',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w900,
                      color: Colors.black,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Работа Тут',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Быстрый вызов специалистов и техники в Приморье',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 28),
                TextField(
                  controller: _nameCtrl,
                  decoration: InputDecoration(
                    labelText: 'Ваше имя',
                    prefixIcon: const Icon(Icons.person_outline),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Номер телефона (+7...)',
                    prefixIcon: const Icon(Icons.phone_outlined),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  value: _selectedCity,
                  decoration: InputDecoration(
                    labelText: 'Ваш город',
                    prefixIcon: const Icon(Icons.location_city),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  items: _cities
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedCity = val);
                  },
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFFCC00),
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _completeRegistration,
                    child: const Text(
                      'Продолжить',
                      style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ServiceCategory {
  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final int basePrice;

  const ServiceCategory({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.basePrice,
  });
}

class HomeRoleSwitcher extends StatefulWidget {
  final String userName;
  final String userPhone;
  final String initialCity;
  final List<String> cities;

  const HomeRoleSwitcher({
    super.key,
    required this.userName,
    required this.userPhone,
    required this.initialCity,
    required this.cities,
  });

  @override
  State<HomeRoleSwitcher> createState() => _HomeRoleSwitcherState();
}

class _HomeRoleSwitcherState extends State<HomeRoleSwitcher> {
  bool _isWorkerMode = false;
  bool _loading = false;

  late String _selectedCity;
  double _balance = 1500.0;
  String _paymentMethod = 'Банковская карта';

  int _selectedServiceIndex = 0;
  int _workersNeeded = 2;

  bool _isSearching = false;
  String _searchStatusText = '';
  Timer? _searchTimer;

  final _addressCtrl = TextEditingController();
  final _commentCtrl = TextEditingController();

  final List<ServiceCategory> _services = const [
    ServiceCategory(
      id: 'loaders',
      title: 'Грузчики',
      subtitle: 'До 30 чел.',
      icon: Icons.fitness_center,
      color: Color(0xFFFFCC00),
      basePrice: 600,
    ),
    ServiceCategory(
      id: 'cargo_taxi',
      title: 'Грузотакси',
      subtitle: 'Фургоны, борт',
      icon: Icons.local_shipping,
      color: Color(0xFFFF9800),
      basePrice: 1200,
    ),
    ServiceCategory(
      id: 'special_tech',
      title: 'Спецтехника',
      subtitle: 'Краны, экскаваторы',
      icon: Icons.agriculture,
      color: Color(0xFF4CAF50),
      basePrice: 2500,
    ),
    ServiceCategory(
      id: 'handyman',
      title: 'Разнорабочие',
      subtitle: 'Уборка, стройка',
      icon: Icons.engineering,
      color: Color(0xFF2196F3),
      basePrice: 550,
    ),
    ServiceCategory(
      id: 'masters',
      title: 'Мастера',
      subtitle: 'Сантехник, электрик',
      icon: Icons.build,
      color: Color(0xFF9C27B0),
      basePrice: 1000,
    ),
    ServiceCategory(
      id: 'nanny',
      title: 'Няня',
      subtitle: 'Присмотр за детьми',
      icon: Icons.child_friendly,
      color: Color(0xFFE91E63),
      basePrice: 500,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _selectedCity = widget.initialCity;
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    _addressCtrl.dispose();
    _commentCtrl.dispose();
    super.dispose();
  }

  Map<String, String> get _headers => {
        'apikey': sbKey,
        'Authorization': 'Bearer $sbKey',
        'Content-Type': 'application/json',
        'Prefer': 'return=representation',
      };

  Widget _buildTopUpButton(BuildContext ctx, int amount) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFFFCC00),
            foregroundColor: Colors.black,
          ),
          onPressed: () {
            setState(() => _balance += amount);
            Navigator.pop(ctx);
          },
          child: Text('+$amount ₽'),
        ),
      ),
    );
  }

  Widget _buildPaymentChip(BuildContext ctx, String method) {
    return ChoiceChip(
      label: Text(method),
      selected: _paymentMethod == method,
      onSelected: (_) {
        setState(() => _paymentMethod = method);
        Navigator.pop(ctx);
      },
    );
  }
}
