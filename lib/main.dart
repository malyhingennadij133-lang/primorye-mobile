import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

const String supabaseUrl = 'https://' 'irwfyswmawiamejjmsjg' '.supabase.co';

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
