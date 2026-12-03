import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

const String supabaseUrl = 'https://supabase.co';
const String supabaseAnonKey = 'sb_publishable_9Y3IES6sn7s1onvGikCaNg_hsISZNc1';

const Color kDarkBg = Color(0xFF111216);
const Color kDarkCard = Color(0xFF1C1E24);
const Color kDarkSurface = Color(0xFF252830);
const Color kDefaultAccent = Color(0xFFF4A261);

final ValueNotifier<ThemeSettings> appThemeNotifier = ValueNotifier(
  const ThemeSettings(isDark: true, accentColor: kDefaultAccent),
);

class ThemeSettings {
  final bool isDark;
  final Color accentColor;
  const ThemeSettings({required this.isDark, required this.accentColor});
}

void main() {
  runApp(const RabotaTutMobileApp());
}

class RabotaTutMobileApp extends StatelessWidget {
  const RabotaTutMobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeSettings>(
      valueListenable: appThemeNotifier,
      builder: (context, settings, _) {
        final isDark = settings.isDark;
        final accent = settings.accentColor;

        return MaterialApp(
          title: 'Работа Тут',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            brightness: isDark ? Brightness.dark : Brightness.light,
            colorScheme: ColorScheme.fromSeed(
              seedColor: accent,
              primary: accent,
              brightness: isDark ? Brightness.dark : Brightness.light,
            ),
            scaffoldBackgroundColor: isDark ? kDarkBg : const Color(0xFFF4F5F7),
            cardColor: isDark ? kDarkCard : Colors.white,
            appBarTheme: AppBarTheme(
              backgroundColor: isDark ? kDarkBg : Colors.white,
              foregroundColor: isDark ? Colors.white : Colors.black,
              elevation: 0,
            ),
            navigationBarTheme: NavigationBarThemeData(
              backgroundColor: isDark ? kDarkCard : Colors.white,
              indicatorColor: accent.withOpacity(0.22),
              labelTextStyle: WidgetStateProperty.resolveWith((states) {
                final selected = states.contains(WidgetState.selected);
                return TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  color: selected ? accent : (isDark ? Colors.white60 : Colors.black54),
                );
              }),
              iconTheme: WidgetStateProperty.resolveWith((states) {
                final selected = states.contains(WidgetState.selected);
                return IconThemeData(
                  color: selected ? accent : (isDark ? Colors.white60 : Colors.black54),
                );
              }),
            ),
          ),
          home: const AuthGateScreen(),
        );
      },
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
    try {
      final res = await http.get(
        Uri.parse('$supabaseUrl/rest/v1/$path'),
        headers: headers,
      );
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return jsonDecode(res.body) as List<dynamic>;
      }
    } catch (_) {}
    return [];
  }

  static Future<Map<String, dynamic>?> insertRow(
      String table, Map<String, dynamic> data) async {
    try {
      final res = await http.post(
        Uri.parse('$supabaseUrl/rest/v1/$table'),
        headers: headers,
        body: jsonEncode(data),
      );
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final list = jsonDecode(res.body) as List<dynamic>;
        if (list.isNotEmpty) return list.first as Map<String, dynamic>;
      }
    } catch (_) {}
    return null;
  }

  static Future<bool> updateRow(
      String table, String id, Map<String, dynamic> data) async {
    try {
      final res = await http.patch(
        Uri.parse('$supabaseUrl/rest/v1/$table?id=eq.$id'),
        headers: headers,
        body: jsonEncode(data),
      );
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {}
    return false;
  }
}
class AuthGateScreen extends StatefulWidget {
  const AuthGateScreen({super.key});

  @override
  State<AuthGateScreen> createState() => _AuthGateScreenState();
}

class _AuthGateScreenState extends State<AuthGateScreen> {
  final phoneCtrl = TextEditingController(text: '+7 ');
  final nameCtrl = TextEditingController();
  bool isWorker = false;
  bool loading = false;

  Future<void> _enterApp() async {
    final phone = phoneCtrl.text.trim();
    if (phone.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Введите номер телефона')),
      );
      return;
    }

    setState(() => loading = true);
    final existing = await SupabaseApi.getTable(
      'profiles?phone=eq.${Uri.encodeComponent(phone)}',
    );

    Map<String, dynamic> profile;
    if (existing.isNotEmpty) {
      profile = existing.first as Map<String, dynamic>;
    } else {
      final created = await SupabaseApi.insertRow('profiles', {
        'phone': phone,
        'full_name': nameCtrl.text.trim().isEmpty
            ? (isWorker ? 'Исполнитель' : 'Заказчик')
            : nameCtrl.text.trim(),
        'role': isWorker ? 'worker' : 'client',
        'balance': isWorker ? 500 : 0,
        'rating': 5.0,
        'is_blocked': false,
      });
      profile = created ??
          {
            'id': 'local_${DateTime.now().millisecondsSinceEpoch}',
            'phone': phone,
            'full_name': nameCtrl.text.trim().isEmpty ? 'Пользователь' : nameCtrl.text.trim(),
            'role': isWorker ? 'worker' : 'client',
            'balance': isWorker ? 500 : 0,
            'rating': 5.0,
          };
    }

    setState(() => loading = false);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => MainShellScreen(
          userProfile: profile,
          initialWorkerMode: isWorker,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark ? kDarkCard : Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: accent.withOpacity(0.35), width: 1.2),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      color: accent.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: accent, width: 1.8),
                    ),
                    child: Text(
                      'РТ',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: accent,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Работа Тут • г. Артём',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Услуги, грузчики, спецтехника и поездки по Приморью',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isDark ? Colors.white60 : Colors.black54,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 22),
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Номер телефона',
                      prefixIcon: Icon(Icons.phone, color: accent),
                      filled: true,
                      fillColor: isDark ? kDarkSurface : Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      labelText: 'Ваше имя (необязательно)',
                      prefixIcon: Icon(Icons.person, color: accent),
                      filled: true,
                      fillColor: isDark ? kDarkSurface : Colors.grey.shade100,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('Я Заказчик')),
                      ButtonSegment(value: true, label: Text('Я Исполнитель')),
                    ],
                    selected: {isWorker},
                    onSelectionChanged: (s) => setState(() => isWorker = s.first),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: loading ? null : _enterApp,
                      child: Text(
                        loading ? 'Вход...' : 'ВОЙТИ В ПРИЛОЖЕНИЕ',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
class MainShellScreen extends StatefulWidget {
  final Map<String, dynamic> userProfile;
  final bool initialWorkerMode;

  const MainShellScreen({
    super.key,
    required this.userProfile,
    this.initialWorkerMode = false,
  });

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int currentTab = 0;
  late bool isWorkerMode;
  late Map<String, dynamic> profile;
  bool loading = true;

  List<Map<String, dynamic>> services = [];
  List<Map<String, dynamic>> machinery = [];
  List<Map<String, dynamic>> taxiLines = [];
  List<Map<String, dynamic>> allOrders = [];

  @override
  void initState() {
    super.initState();
    isWorkerMode = widget.initialWorkerMode;
    profile = Map<String, dynamic>.from(widget.userProfile);
    loadAllData();
  }

  Future<void> loadAllData() async {
    setState(() => loading = true);
    final srv = await SupabaseApi.getTable('services?is_active=eq.true&order=sort_order.asc');
    final mach = await SupabaseApi.getTable('machinery_types?is_active=eq.true&order=sort_order.asc');
    final taxi = await SupabaseApi.getTable('taxi_lines?is_active=eq.true&order=sort_order.asc');
    final ord = await SupabaseApi.getTable('orders?order=created_at.desc');

    if (profile['phone'] != null) {
      final freshProf = await SupabaseApi.getTable(
        'profiles?phone=eq.${Uri.encodeComponent(profile['phone'].toString())}',
      );
      if (freshProf.isNotEmpty) {
        profile = Map<String, dynamic>.from(freshProf.first as Map);
      }
    }

    setState(() {
      services = srv.cast<Map<String, dynamic>>();
      machinery = mach.cast<Map<String, dynamic>>();
      taxiLines = taxi.cast<Map<String, dynamic>>();
      allOrders = ord.cast<Map<String, dynamic>>();
      loading = false;
    });
  }

  List<Map<String, dynamic>> get openOrders =>
      allOrders.where((o) => o['status'] == 'open').toList();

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

    if (id == 'taxi' && !isWorkerMode) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ClientTaxiMapOrderScreen(
            userPhone: profile['phone']?.toString() ?? '',
            onOrderCreated: loadAllData,
          ),
        ),
      );
      return;
    }

    if (id == 'special_machinery' && !isWorkerMode) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MachineryCatalogScreen(
            machinery: machinery,
            userPhone: profile['phone']?.toString() ?? '',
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
            workerProfile: profile,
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
            workerProfile: profile,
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
            userPhone: profile['phone']?.toString() ?? '',
            onOrderCreated: loadAllData,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final balance = profile['balance'] ?? 0;
    final accent = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Работа Тут', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19)),
            if (isWorkerMode)
              Text(
                'Кошелёк: $balance ₽',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: accent),
              ),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: loadAllData),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ChoiceChip(
              label: Text(
                isWorkerMode ? 'Исполнитель' : 'Заказчик',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
              selected: isWorkerMode,
              selectedColor: accent,
              backgroundColor: isDark ? kDarkCard : Colors.grey.shade200,
              labelStyle: TextStyle(
                color: isWorkerMode ? Colors.black : (isDark ? Colors.white : Colors.black),
              ),
              onSelected: (val) => setState(() => isWorkerMode = val),
            ),
          ),
        ],
      ),
      body: loading
          ? Center(child: CircularProgressIndicator(color: accent))
          : IndexedStack(
              index: currentTab,
              children: [
                _buildServicesGrid(accent, isDark),
                ArtyomMapScreen(openOrders: openOrders, services: services),
                OrdersHistoryScreen(
                  allOrders: allOrders,
                  userPhone: profile['phone']?.toString() ?? '',
                  isWorkerMode: isWorkerMode,
                  onRefresh: loadAllData,
                ),
                WalletAndProfileScreen(
                  profile: profile,
                  isWorkerMode: isWorkerMode,
                  onRefresh: loadAllData,
                ),
              ],
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentTab,
        onDestinationSelected: (idx) => setState(() => currentTab = idx),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.grid_view), label: 'Услуги'),
          NavigationDestination(icon: Icon(Icons.map), label: 'Карта Артёма'),
          NavigationDestination(icon: Icon(Icons.receipt_long), label: 'Заказы'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet), label: 'Кабинет'),
        ],
      ),
    );
  }
  Widget _buildServicesGrid(Color accent, bool isDark) {
    return RefreshIndicator(
      color: accent,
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
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? kDarkCard : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isDark ? Colors.white.withOpacity(0.06) : Colors.black.withOpacity(0.06),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: accent.withOpacity(0.16),
                        child: Icon(_getServiceIcon(id), color: accent, size: 26),
                      ),
                      if (isWorkerMode && count > 0)
                        Positioned(
                          right: -6,
                          top: -6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(                              color: Colors.redAccent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '$count',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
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
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.white54 : Colors.grey.shade600,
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

     class ClientTaxiMapOrderScreen extends StatefulWidget {
  final String userPhone;
  final VoidCallback onOrderCreated;

  const ClientTaxiMapOrderScreen({
    super.key,
    required this.userPhone,
    required this.onOrderCreated,
  });

  @override
  State<ClientTaxiMapOrderScreen> createState() => _ClientTaxiMapOrderScreenState();
}

class _ClientTaxiMapOrderScreenState extends State<ClientTaxiMapOrderScreen> {
  final MapController _mapController = MapController();
  final fromCtrl = TextEditingController(text: 'Бабушкина улица, 8');
  final toCtrl = TextEditingController();
  final meetingCtrl = TextEditingController();

  int selectedTariffIndex = 0;
  bool submitting = false;

  static const LatLng _artyomPin = LatLng(43.3596, 132.1892);

  static const List<Map<String, dynamic>> tariffs = [
    {'id': 'nearest', 'title': 'Легковые', 'price': 175, 'icon': Icons.directions_car_filled},
    {'id': 'courier', 'title': 'Доставка', 'price': 175, 'icon': Icons.inventory_2},
    {'id': 'cargo', 'title': 'Грузовые', 'price': 300, 'icon': Icons.local_shipping},
    {'id': 'buy_deliver', 'title': 'Купим и привезём', 'price': 250, 'icon': Icons.shopping_bag},
    {'id': 'intercity', 'title': 'Межгород', 'price': 800, 'icon': Icons.route},
  ];

  static const List<String> quickPlaces = [
    'Авиатор ТРЦ',
    'Баумана улица, 1',
    'Вокзал Артём',
    'Фрунзе, 45',
  ];

  void _editAddressDialog({
    required String title,
    required TextEditingController controller,
    required String hint,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = Theme.of(context).colorScheme.primary;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? kDarkCard : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(
                hintText: hint,
                filled: true,
                fillColor: isDark ? kDarkSurface : Colors.grey.shade100,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Colors.black,
                ),
                onPressed: () {
                  setState(() {});
                  Navigator.pop(ctx);
                },
                child: const Text('Готово', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitTaxiOrder() async {
    if (fromCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Укажите адрес подачи')),
      );
      return;
    }

    setState(() => submitting = true);
    final chosen = tariffs[selectedTariffIndex];
    final desc = meetingCtrl.text.trim().isNotEmpty
        ? 'Место встречи: ${meetingCtrl.text.trim()}'
        : '';

    final created = await SupabaseApi.insertRow('orders', {
      'service_id': 'taxi',
      'sub_category': chosen['title'],
      'taxi_line_id': chosen['id'],
      'client_phone': widget.userPhone,
      'address_from': fromCtrl.text.trim(),
      'address_to': toCtrl.text.trim(),
      'description': desc,
      'payment_method': 'cash',
      'price': chosen['price'],
      'required_workers': 1,
      'assigned_workers': 0,
      'status': 'open',
    });

    setState(() => submitting = false);
    if (created != null && mounted) {
      widget.onOrderCreated();
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Заказ «${chosen['title']}» отправлен водителям!')),
      );
    }
  }
  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? kDarkCard : Colors.white;
    final surfaceBg = isDark ? kDarkSurface : const Color(0xFFF3F4F6);
    final chosenTariff = tariffs[selectedTariffIndex];

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: const MapOptions(initialCenter: _artyomPin, initialZoom: 15.0),
            children: [
              TileLayer(
                urlTemplate: isDark
                    ? 'https://{s}://{z}/{x}/{y}{r}.png'
                    : 'https://openstreetmap.org{z}/{x}/{y}.png',
                subdomains: const ['a', 'b', 'c', 'd'],
                userAgentPackageName: 'ru.primorye.primorye_app',
              ),
              MarkerLayer(
                markers: [
                  Marker(
                    point: const LatLng(43.3603, 132.1904),
                    width: 36,
                    height: 36,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: accent.withOpacity(0.25),
                      ),
                      child: Center(
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isDark ? Colors.white : Colors.black87,
                            border: Border.all(color: accent, width: 3),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          Positioned(
            top: MediaQuery.of(context).size.height * 0.19,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: const BoxDecoration(
                      color: Color(0xFFD91E18),
                      shape: BoxShape.circle,
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('2', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold, height: 1.0)),
                        Text('мин', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  Container(width: 3, height: 14, color: isDark ? Colors.white : Colors.black),
                  Container(width: 8, height: 8, decoration: BoxDecoration(color: accent, shape: BoxShape.circle)),
                ],
              ),
            ),
          ),
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 14,
            child: CircleAvatar(
              backgroundColor: cardBg.withOpacity(0.92),
              child: IconButton(
                icon: Icon(Icons.arrow_back, color: isDark ? Colors.white : Colors.black),
                onPressed: () => Navigator.pop(context),
              ),
            ),          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: EdgeInsets.fromLTRB(14, 14, 14, MediaQuery.of(context).padding.bottom + 12),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                border: Border(top: BorderSide(color: accent.withOpacity(0.25), width: 1)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InkWell(
                    onTap: () => _editAddressDialog(title: 'Откуда поедете', controller: fromCtrl, hint: 'Улица, дом в г. Артём'),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(color: surfaceBg, borderRadius: BorderRadius.circular(16)),
                      child: Row(
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: const Color(0xFFD91E18), width: 5),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Откуда поедете', style: TextStyle(fontSize: 11, color: isDark ? Colors.white54 : Colors.black54)),
                                const SizedBox(height: 2),
                                Text(
                                  fromCtrl.text.isEmpty ? 'Указать адрес' : fromCtrl.text,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () => _editAddressDialog(title: 'Место встречи / подъезд', controller: meetingCtrl, hint: 'Например: 2 подъезд, у шлагбаума'),
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                color: cardBg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: accent.withOpacity(0.3)),
                              ),
                              child: Text(
                                meetingCtrl.text.isEmpty ? 'Место\nвстречи' : meetingCtrl.text,
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: accent, height: 1.15),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () => _editAddressDialog(title: 'Куда поедете', controller: toCtrl, hint: 'Введите конечный адрес'),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(color: surfaceBg, borderRadius: BorderRadius.circular(16)),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 12,
                            backgroundColor: accent.withOpacity(0.2),
                            child: Icon(Icons.flag, size: 14, color: accent),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              toCtrl.text.isEmpty ? 'Куда поедете' : toCtrl.text,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: toCtrl.text.isEmpty ? (isDark ? Colors.white60 : Colors.black54) : (isDark ? Colors.white : Colors.black),
                              ),
                            ),
                          ),
                          Icon(Icons.chevron_right, size: 20, color: isDark ? Colors.white70 : Colors.black87),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: quickPlaces.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, idx) {
                        final place = quickPlaces[idx];
                        return InkWell(
                          onTap: () => setState(() => toCtrl.text = place),
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(color: surfaceBg, borderRadius: BorderRadius.circular(18)),
                            child: Row(
                              children: [
                                Icon(Icons.location_on, size: 15, color: accent),
                                const SizedBox(width: 6),
                                Text(place, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 102,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: tariffs.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (context, idx) {
                        final t = tariffs[idx];
                        final selected = idx == selectedTariffIndex;
                        return GestureDetector(
                          onTap: () => setState(() => selectedTariffIndex = idx),
                          child: Container(
                            width: 106,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: surfaceBg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: selected ? accent : Colors.transparent, width: 2),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(t['icon'] as IconData, size: 32, color: selected ? accent : (isDark ? Colors.white70 : Colors.black87)),
                                const SizedBox(height: 6),
                                Text(t['title'] as String, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                const SizedBox(height: 2),
                                Text('от ${t['price']} ₽', style: TextStyle(fontSize: 12, color: selected ? accent : (isDark ? Colors.white54 : Colors.black54), fontWeight: selected ? FontWeight.bold : FontWeight.normal)),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      onPressed: submitting ? null : _submitTaxiOrder,
                      child: Text(
                        submitting ? 'Поиск машины...' : 'ЗАКАЗАТЬ • ${chosenTariff['title'].toString().toUpperCase()} ОТ ${chosenTariff['price']} ₽',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
class ArtyomMapScreen extends StatelessWidget {
  final List<Map<String, dynamic>> openOrders;
  final List<Map<String, dynamic>> services;

  const ArtyomMapScreen({
    super.key,
    required this.openOrders,
    required this.services,
  });

  @override
  Widget build(BuildContext context) {
    const artyomCenter = LatLng(43.3596, 132.1892);
    final accent = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final markers = <Marker>[
      Marker(
        point: const LatLng(43.3596, 132.1892),
        width: 44,
        height: 44,
        child: Icon(Icons.local_taxi, color: accent, size: 34),
      ),
      const Marker(
        point: LatLng(43.3645, 132.1980),
        width: 44,
        height: 44,
        child: Icon(Icons.engineering, color: Colors.lightBlueAccent, size: 32),
      ),
      const Marker(
        point: LatLng(43.3530, 132.1795),
        width: 44,
        height: 44,
        child: Icon(Icons.agriculture, color: Colors.deepOrangeAccent, size: 32),
      ),
    ];

    for (int i = 0; i < openOrders.length; i++) {
      final o = openOrders[i];
      final offsetLat = 43.3596 + ((i % 5) - 2) * 0.004;
      final offsetLng = 132.1892 + (((i * 2) % 5) - 2) * 0.006;
      markers.add(
        Marker(
          point: LatLng(offsetLat, offsetLng),
          width: 46,
          height: 46,
          child: GestureDetector(
            onTap: () {
              showModalBottomSheet(
                context: context,
                backgroundColor: isDark ? kDarkCard : Colors.white,
                builder: (_) => Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Активный заказ • ${o['price']} ₽', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: accent)),
                      const SizedBox(height: 8),
                      Text('Адрес: ${o['address_from']}'),
                      if ((o['description'] ?? '').toString().isNotEmpty) Text('Задача: ${o['description']}'),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              );
            },
            child: const Icon(Icons.location_on, color: Colors.redAccent, size: 38),
          ),
        ),
      );
    }

    return Stack(
      children: [
        FlutterMap(
          options: const MapOptions(initialCenter: artyomCenter, initialZoom: 13.2),
          children: [
            TileLayer(
              urlTemplate: isDark
                  ? 'https://{s}://{z}/{x}/{y}{r}.png'
                  : 'https://openstreetmap.org{z}/{x}/{y}.png',
              subdomains: const ['a', 'b', 'c', 'd'],
              userAgentPackageName: 'ru.primorye.primorye_app',
            ),
            MarkerLayer(markers: markers),
          ],
        ),
        Positioned(
          top: 12,
          left: 12,
          right: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: (isDark ? kDarkCard : Colors.white).withOpacity(0.95),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: accent.withOpacity(0.4)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('г. Артём • Онлайн-радар', style: TextStyle(fontWeight: FontWeight.bold)),
                Text('Заявок: ${openOrders.length}', style: TextStyle(color: accent, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

          ),
          Positioned(
            right: 16,
            bottom: MediaQuery.of(context).size.height * 0.49,
            child: GestureDetector(
              onTap: () => _mapController.move(_artyomPin, 15.0),
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: cardBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: accent.withOpacity(0.35)),
                ),
                child: Icon(Icons.near_me, color: accent, size: 22),
              ),
            ),
          ),
class OrdersHistoryScreen extends StatelessWidget {
  final List<Map<String, dynamic>> allOrders;
  final String userPhone;
  final bool isWorkerMode;
  final VoidCallback onRefresh;

  const OrdersHistoryScreen({
    super.key,
    required this.allOrders,
    required this.userPhone,
    required this.isWorkerMode,
    required this.onRefresh,
  });

  Future<void> _closeOrder(BuildContext context, String orderId) async {
    final ok = await SupabaseApi.updateRow('orders', orderId, {'status': 'completed'});
    if (ok && context.mounted) {
      onRefresh();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заказ завершён!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final myOrders = isWorkerMode
        ? allOrders.where((o) => (o['assigned_workers'] ?? 0) > 0).toList()
        : allOrders.where((o) => o['client_phone'] == userPhone || allOrders.length < 15).toList();

    if (myOrders.isEmpty) {
      return const Center(child: Text('История заказов пока пуста'));
    }

    return RefreshIndicator(
      color: accent,
      onRefresh: () async => onRefresh(),
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: myOrders.length,
        itemBuilder: (context, index) {
          final o = myOrders[index];
          final status = o['status'] ?? 'open';
          final isOpen = status == 'open';

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark ? kDarkCard : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? Colors.white.withOpacity(0.06) : Colors.black.withOpacity(0.06),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      o['sub_category'] ?? o['service_id'] ?? 'Заказ',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isOpen ? accent.withOpacity(0.2) : Colors.green.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        isOpen ? 'Активен' : 'Завершён',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isOpen ? accent : Colors.greenAccent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text('Адрес: ${o['address_from']}'),
                if ((o['address_to'] ?? '').toString().isNotEmpty)
                  Text('Куда: ${o['address_to']}'),
                if ((o['client_phone'] ?? '').toString().isNotEmpty)
                  Text('Телефон: ${o['client_phone']}'),
                Text('Сумма: ${o['price']} ₽ • Набрано: ${o['assigned_workers']}/${o['required_workers']}'),
                if (isOpen) ...[
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.black,
                    ),
                    icon: const Icon(Icons.check_circle, size: 18),
                    label: const Text('Завершить заказ', style: TextStyle(fontWeight: FontWeight.bold)),
                    onPressed: () => _closeOrder(context, o['id'].toString()),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
class WalletAndProfileScreen extends StatelessWidget {
  final Map<String, dynamic> profile;
  final bool isWorkerMode;
  final VoidCallback onRefresh;

  const WalletAndProfileScreen({
    super.key,
    required this.profile,
    required this.isWorkerMode,
    required this.onRefresh,
  });

  static const List<Map<String, dynamic>> accentOptions = [
    {'name': 'Янтарный', 'color': Color(0xFFF4A261)},
    {'name': 'Золотой', 'color': Color(0xFFFFCC00)},
    {'name': 'Изумруд', 'color': Color(0xFF2EC4B6)},
    {'name': 'Небесный', 'color': Color(0xFF3A86FF)},
    {'name': 'Малиновый', 'color': Color(0xFFFF4D6D)},
  ];

  Future<void> _topUpDemo(BuildContext context) async {
    final current = (profile['balance'] ?? 0) as num;
    final id = profile['id']?.toString() ?? '';
    if (id.startsWith('local_')) return;

    final ok = await SupabaseApi.updateRow('profiles', id, {'balance': current + 500});
    if (ok && context.mounted) {
      onRefresh();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Баланс пополнен на +500 ₽')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final balance = profile['balance'] ?? 0;
    final accent = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          decoration: BoxDecoration(
            color: isDark ? kDarkCard : Colors.white,
            borderRadius: BorderRadius.circular(18),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: accent.withOpacity(0.2),
              child: Icon(Icons.person, color: accent),
            ),
            title: Text(
              profile['full_name'] ?? 'Пользователь',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('${profile['phone']} • Рейтинг ★ ${profile['rating'] ?? 5.0}'),
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: isDark ? kDarkCard : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: accent.withOpacity(0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Баланс кошелька', style: TextStyle(color: isDark ? Colors.white60 : Colors.black54)),
              const SizedBox(height: 6),
              Text('$balance ₽', style: TextStyle(color: accent, fontSize: 30, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(
                'Комиссия сервиса за принятие заказа: 10% (списывается автоматически при отклике исполнителя).',
                style: TextStyle(color: isDark ? Colors.white54 : Colors.black54, fontSize: 12),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: accent, foregroundColor: Colors.black),
                icon: const Icon(Icons.add),
                label: const Text('Пополнить баланс (+500 ₽)', style: TextStyle(fontWeight: FontWeight.bold)),
                onPressed: () => _topUpDemo(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: isDark ? kDarkCard : Colors.white,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Оформление приложения', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Тёмный режим'),
                  Switch(
                    value: isDark,
                    activeColor: accent,
                    onChanged: (val) {
                      appThemeNotifier.value = ThemeSettings(
                        isDark: val,
                        accentColor: appThemeNotifier.value.accentColor,
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text('Выберите цвет кнопок и иконок:', style: TextStyle(fontSize: 13)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                children: accentOptions.map((item) {
                  final color = item['color'] as Color;
                  final selected = color.value == accent.value;
                  return GestureDetector(
                    onTap: () {
                      appThemeNotifier.value = ThemeSettings(
                        isDark: appThemeNotifier.value.isDark,
                        accentColor: color,
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: selected ? color : Colors.transparent, width: 2),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(radius: 8, backgroundColor: color),
                          const SizedBox(width: 8),
                          Text(item['name'] as String, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          icon: const Icon(Icons.logout),
          label: const Text('Сменить номер телефона'),
          onPressed: () {
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const AuthGateScreen()));
          },
        ),
      ],
    );
  }
}
class MachineryCatalogScreen extends StatelessWidget {
  final List<Map<String, dynamic>> machinery;
  final String userPhone;
  final VoidCallback onOrderCreated;

  const MachineryCatalogScreen({
    super.key,
    required this.machinery,
    required this.userPhone,
    required this.onOrderCreated,
  });

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
                    userPhone: userPhone,
                    onOrderCreated: onOrderCreated,
                  ),
                ),
              );
            },
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? kDarkCard : Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.local_shipping, size: 32, color: accent),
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
                    style: TextStyle(fontSize: 11, color: isDark ? Colors.white54 : Colors.grey.shade600),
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
  final Map<String, dynamic> workerProfile;
  final VoidCallback onRefresh;

  const TaxiDriverLinesScreen({
    super.key,
    required this.taxiLines,
    required this.orders,
    required this.workerProfile,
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
    final accent = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final visibleLines = hideEmpty
        ? widget.taxiLines.where((l) {
            final c = widget.orders.where((o) => o['taxi_line_id'] == l['id']).length;
            return c > 0;
          }).toList()
        : widget.taxiLines;

    return Scaffold(
      appBar: AppBar(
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
              child: Text(
                onLine ? 'НА ЛИНИИ' : 'НЕ НА ЛИНИИ',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: isDark ? kDarkCard : const Color(0xFFF2F2F2),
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
                          workerProfile: widget.workerProfile,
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
                          Icon(Icons.bolt, color: accent, size: 22),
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
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: accent,
                            ),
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
  final String userPhone;
  final VoidCallback onOrderCreated;

  const CreateOrderScreen({
    super.key,
    required this.service,
    this.subCategory,
    required this.userPhone,
    required this.onOrderCreated,
  });

  @override
  State<CreateOrderScreen> createState() => _CreateOrderScreenState();
}

class _CreateOrderScreenState extends State<CreateOrderScreen> {
  final addressFromCtrl = TextEditingController();
  final addressToCtrl = TextEditingController();
  late final TextEditingController phoneCtrl;
  final descCtrl = TextEditingController();
  int workersCount = 1;
  String paymentMethod = 'cash';
  bool submitting = false;

  @override
  void initState() {
    super.initState();
    phoneCtrl = TextEditingController(text: widget.userPhone);
  }

  Future<void> _submitOrder() async {
    if (addressFromCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Укажите адрес подачи')),
      );
      return;
    }
    setState(() => submitting = true);
    final basePrice = (widget.service['base_price'] ?? 1000) as num;
    final totalPrice = basePrice * workersCount;

    final created = await SupabaseApi.insertRow('orders', {
      'service_id': widget.service['id'],
      'sub_category': widget.subCategory,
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
    if (created != null && mounted) {
      widget.onOrderCreated();
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Заявка успешно создана!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxWorkers = (widget.service['max_workers'] ?? 1) as int;
    final basePrice = (widget.service['base_price'] ?? 1000) as num;
    final accent = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    InputDecoration fieldDeco(String label) => InputDecoration(
          labelText: label,
          filled: true,
          fillColor: isDark ? kDarkCard : Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text(widget.service['title'] ?? 'Оформление заказа')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: addressFromCtrl,
            decoration: fieldDeco('Адрес подачи (г. Артём, улица, дом)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: addressToCtrl,
            decoration: fieldDeco('Куда (если требуется)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: fieldDeco('Ваш телефон для связи'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: descCtrl,
            maxLines: 3,
            decoration: fieldDeco('Комментарий / список покупок / детали задачи'),
          ),
          if (maxWorkers > 1) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? kDarkCard : Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Количество человек/ед.: $workersCount (до $maxWorkers)',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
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
              style: ElevatedButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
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
  final Map<String, dynamic> workerProfile;
  final VoidCallback onRefresh;

  const WorkerOrdersListScreen({
    super.key,
    required this.service,
    required this.orders,
    required this.workerProfile,
    required this.onRefresh,
  });

  Future<void> _takeOrder(
      BuildContext context, Map<String, dynamic> order, int addCount) async {
    final price = (order['price'] ?? 1000) as num;
    final requiredCount = (order['required_workers'] ?? 1) as int;
    final sharePrice = (price / requiredCount) * addCount;
    final commission = (sharePrice * 0.10).round();

    final currentBalance = (workerProfile['balance'] ?? 0) as num;
    if (currentBalance < commission) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Недостаточно средств на балансе. Нужна комиссия $commission ₽')),
      );
      return;
    }

    final current = (order['assigned_workers'] ?? 0) as int;
    final nextCount = (current + addCount) > requiredCount ? requiredCount : (current + addCount);

    final ok = await SupabaseApi.updateRow('orders', order['id'] as String, {
      'assigned_workers': nextCount,
    });

    final profId = workerProfile['id']?.toString() ?? '';
    if (ok && profId.isNotEmpty && !profId.startsWith('local_')) {
      await SupabaseApi.updateRow('profiles', profId, {
        'balance': currentBalance - commission,
      });
    }

    if (ok && context.mounted) {
      onRefresh();
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Заказ принят (+$addCount чел.). Списана комиссия $commission ₽. Тел. клиента: ${order['client_phone'] ?? 'не указан'}',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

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

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: isDark ? kDarkCard : Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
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
                          Text(
                            '${o['price']} ₽',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: accent,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('Откуда: ${o['address_from']}'),
                      if ((o['address_to'] ?? '').toString().isNotEmpty)
                        Text('Куда: ${o['address_to']}'),
                      if ((o['description'] ?? '').toString().isNotEmpty)
                        Text('Задача: ${o['description']}'),
                      if (req > 1)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            'Набрано: $ass из $req чел.',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: accent,
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: [
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: accent,
                              foregroundColor: Colors.black,
                            ),
                            onPressed: () => _takeOrder(context, o, 1),
                            child: const Text('Взять за себя', style: TextStyle(fontWeight: FontWeight.bold)),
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
                );
              },
            ),
    );
  }
}
          
