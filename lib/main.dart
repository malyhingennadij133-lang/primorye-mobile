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
