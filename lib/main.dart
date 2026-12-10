import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/database_service.dart';
import 'services/gemini_service.dart';
import 'services/weather_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DatabaseService.instance.database;
  runApp(const SiagaCuacaApp());
}

class SiagaCuacaApp extends StatelessWidget {
  const SiagaCuacaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SiagaCuaca',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0D47A1)),
        useMaterial3: true,
      ),
      home: const MainNavigationScreen(),
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;
  String _selectedCity = 'Jakarta Selatan';
  DataMap? _weatherData;
  bool _isOfflineMode = false;
  bool _isLoading = false;
  bool _aiConsentGranted = false;

  @override
  void initState() {
    super.initState();
    _loadPreferencesAndWeather();
  }

  Future<void> _loadPreferencesAndWeather() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _selectedCity = prefs.getString('selected_city') ?? 'Jakarta Selatan';
      _aiConsentGranted = prefs.getBool('ai_consent') ?? false;
    });

    // 1. Baca cache SQLite terlebih dahulu (Offline-First)
    final cached = await DatabaseService.instance.getWeatherCache();
    if (cached != null) {
      setState(() => _weatherData = cached);
    }

    // 2. Sinkronkan dengan Open-Meteo API
    await _refreshWeather();
  }

  Future<void> _refreshWeather() async {
    setState(() => _isLoading = true);
    try {
      final freshData = await WeatherService.fetchWeather(_selectedCity);
      if (!mounted) return;
      setState(() {
        _weatherData = freshData;
        _isOfflineMode = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isOfflineMode = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jaringan tidak tersedia. Menampilkan data cache offline terakhir.'),
          backgroundColor: Colors.orange,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _changeCity(String newCity) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('selected_city', newCity);
    setState(() => _selectedCity = newCity);
    await _refreshWeather();
  }

  Future<void> _updateAiConsent(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('ai_consent', value);
    setState(() => _aiConsentGranted = value);
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeWeatherTab(
        selectedCity: _selectedCity,
        weatherData: _weatherData,
        isOffline: _isOfflineMode,
        isLoading: _isLoading,
        onCityChanged: _changeCity,
        onRefresh: _refreshWeather,
      ),
      const EmergencyPrepTab(),
      AiAssistantTab(
        selectedCity: _selectedCity,
        weatherData: _weatherData,
        consentGranted: _aiConsentGranted,
        onGrantConsent: () => _updateAiConsent(true),
      ),
      PrivacyAndEmergencyTab(
        consentGranted: _aiConsentGranted,
        onConsentChanged: _updateAiConsent,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('SiagaCuaca — Kesiapsiagaan Bencana'),
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
      ),
      body: screens[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.cloud_outlined), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.backpack_outlined), label: 'Tas Siaga'),
          NavigationDestination(icon: Icon(Icons.smart_toy_outlined), label: 'Asisten AI'),
          NavigationDestination(icon: Icon(Icons.shield_outlined), label: 'Privasi'),
        ],
      ),
    );
  }
}

// ============================================================================
// TAB 1: HOME CUACA & INDIKATOR RISIKO BANJIR
// ============================================================================
class HomeWeatherTab extends StatelessWidget {
  final String selectedCity;
  final DataMap? weatherData;
  final bool isOffline;
  final bool isLoading;
  final ValueChanged<String> onCityChanged;
  final VoidCallback onRefresh;

  const HomeWeatherTab({
    super.key,
    required this.selectedCity,
    required this.weatherData,
    required this.isOffline,
    required this.isLoading,
    required this.onCityChanged,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final riskText = (weatherData?['risk_level'] as String?) ?? 'Loading status...';
    final isDanger = riskText.contains('SIAGA');
    final isWarning = riskText.contains('WASPADA');

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (isOffline)
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.amber.shade100,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.amber.shade700),
            ),
            child: const Row(
              children: [
                Icon(Icons.wifi_off, color: Colors.black87),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Mode Offline: Menampilkan data cache terakhir dari SQLite.',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        Row(
          children: [
            const Icon(Icons.location_city, color: Colors.blue),
            const SizedBox(width: 8),
            const Text('Wilayah Pantauan:', style: TextStyle(fontWeight: FontWeight.bold)),
            const Spacer(),
            DropdownButton<String>(
              value: selectedCity,
              items: WeatherService.cityCoordinates.keys
                  .map((city) => DropdownMenuItem(value: city, child: Text(city)))
                  .toList(),
              onChanged: (val) {
                if (val != null) onCityChanged(val);
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          color: isDanger
              ? Colors.red.shade50
              : (isWarning ? Colors.orange.shade50 : Colors.green.shade50),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  riskText,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDanger
                        ? Colors.red.shade900
                        : (isWarning ? Colors.orange.shade900 : Colors.green.shade900),
                  ),
                ),
                const Divider(height: 20),
                if (weatherData == null)
                  const Text('Belum ada data cuaca tersimpan. Tekan Refresh saat online.')
                else ...[
                  Text('Suhu Udara: ${weatherData!['temperature']} °C', style: const TextStyle(fontSize: 15)),
                  const SizedBox(height: 4),
                  Text('Curah Hujan: ${weatherData!['precipitation']} mm', style: const TextStyle(fontSize: 15)),
                  const SizedBox(height: 4),
                  Text('Kecepatan Angin: ${weatherData!['wind_speed']} km/jam', style: const TextStyle(fontSize: 15)),
                  const SizedBox(height: 10),
                  Text(
                    'Update terakhir: ${weatherData!['updated_at']}',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: isLoading ? null : onRefresh,
          icon: isLoading
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.refresh),
          label: Text(isLoading ? 'Updating...' : 'Refresh Data Open-Meteo'),
        ),
      ],
    );
  }
}

// ============================================================================
// TAB 2: TAS SIAGA & CATATAN KONDISI LOKAL (SQLITE CRUD)
// ============================================================================
class EmergencyPrepTab extends StatefulWidget {
  const EmergencyPrepTab({super.key});

  @override
  State<EmergencyPrepTab> createState() => _EmergencyPrepTabState();
}

class _EmergencyPrepTabState extends State<EmergencyPrepTab> {
  List<DataMap> _checklist = [];
  List<DataMap> _logs = [];
  final TextEditingController _noteController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadLocalData();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _loadLocalData() async {
    final items = await DatabaseService.instance.getChecklist();
    final logs = await DatabaseService.instance.getLogs();
    if (mounted) {
      setState(() {
        _checklist = items;
        _logs = logs;
      });
    }
  }

  Future<void> _submitLog() async {
    final text = _noteController.text.trim();
    if (text.isEmpty || text.length < 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Catatan kondisi minimal 5 karakter dan tidak boleh kosong.')),
      );
      return;
    }
    await DatabaseService.instance.addLog(text);
    _noteController.clear();
    await _loadLocalData();
  }

  @override
  Widget build(BuildContext context) {
    final checkedCount = _checklist.where((e) => e['is_checked'] == 1).length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Checklist Tas Siaga ($checkedCount/${_checklist.length} Ready)',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ..._checklist.map((item) {
          final isChecked = item['is_checked'] == 1;
          return CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(item['item_name'] as String),
            value: isChecked,
            onChanged: (val) async {
              await DatabaseService.instance.toggleChecklist(
                item['id'] as int,
                val ?? false,
              );
              await _loadLocalData();
            },
          );
        }),
        const Divider(height: 28),
        const Text(
          'Catatan Kondisi Lingkungan Sekitar (Offline SQLite)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _noteController,
          maxLength: 150,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            hintText: 'Contoh: Hujan deras 1 jam, air selokan mulai naik...',
          ),
        ),
        ElevatedButton.icon(
          onPressed: _submitLog,
          icon: const Icon(Icons.save),
          label: const Text('Simpan Catatan Lokal'),
        ),
        const SizedBox(height: 12),
        ..._logs.map((log) => Card(
              child: ListTile(
                title: Text(log['note'] as String),
                subtitle: Text(log['created_at'] as String),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () async {
                    await DatabaseService.instance.deleteLog(log['id'] as int);
                    await _loadLocalData();
                  },
                ),
              ),
            )),
      ],
    );
  }
}

// ============================================================================
// TAB 3: ASISTEN KESIAPSIAGAAN AI (GEMINI + GUARDRAIL)
// ============================================================================
class AiAssistantTab extends StatefulWidget {
  final String selectedCity;
  final DataMap? weatherData;
  final bool consentGranted;
  final VoidCallback onGrantConsent;

  const AiAssistantTab({
    super.key,
    required this.selectedCity,
    required this.weatherData,
    required this.consentGranted,
    required this.onGrantConsent,
  });

  @override
  State<AiAssistantTab> createState() => _AiAssistantTabState();
}

class _AiAssistantTabState extends State<AiAssistantTab> {
  final TextEditingController _questionController = TextEditingController();
  String _aiResponse = '';
  bool _isGenerating = false;

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _askAi() async {
    final query = _questionController.text.trim();
    if (query.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan pertanyaan seputar kesiapsiagaan terlebih dahulu.')),
      );
      return;
    }

    setState(() => _isGenerating = true);
    try {
      final result = await GeminiService.askMitigationAdvice(
        city: widget.selectedCity,
        precipitation: (widget.weatherData?['precipitation'] as num?)?.toDouble() ?? 0.0,
        windSpeed: (widget.weatherData?['wind_speed'] as num?)?.toDouble() ?? 0.0,
        riskLevel: (widget.weatherData?['risk_level'] as String?) ?? 'AMAN',
        userQuestion: query,
      );
      if (mounted) setState(() => _aiResponse = result);
    } catch (e) {
      if (mounted) {
        setState(() => _aiResponse = 'Gagal terhubung ke layanan AI. Periksa koneksi internet Anda.');
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.consentGranted) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.privacy_tip_outlined, size: 56, color: Colors.blue),
            const SizedBox(height: 12),
            const Text(
              'Persetujuan Pemrosesan Data AI (UU PDP)',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Untuk memberikan panduan mitigasi, aplikasi hanya mengirimkan nama kota umum dan parameter cuaca ke layanan Gemini AI. Identitas pribadi dan koordinat GPS presisi TIDAK dikirimkan.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: widget.onGrantConsent,
              child: const Text('Saya Setuju & Lanjutkan'),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Konteks Aktif: ${widget.selectedCity}', style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        TextField(
          controller: _questionController,
          maxLength: 200,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
            labelText: 'Tanya langkah mitigasi (misal: Apa yang harus diamankan saat hujan lebat?)',
          ),
        ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _isGenerating ? null : _askAi,
          icon: const Icon(Icons.auto_awesome),
          label: Text(_isGenerating ? 'Generating...' : 'Minta Saran Mitigasi AI'),
        ),
        const SizedBox(height: 16),
        if (_aiResponse.isNotEmpty)
          Card(
            color: Colors.blue.shade50,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(_aiResponse, style: const TextStyle(height: 1.4)),
            ),
          ),
      ],
    );
  }
}

// ============================================================================
// TAB 4: PRIVASI UU PDP & NOMOR DARURAT
// ============================================================================
class PrivacyAndEmergencyTab extends StatelessWidget {
  final bool consentGranted;
  final ValueChanged<bool> onConsentChanged;

  const PrivacyAndEmergencyTab({
    super.key,
    required this.consentGranted,
    required this.onConsentChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Kontrol Perlindungan Data Pribadi (UU No. 27/2022)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Persetujuan Layanan Asisten AI'),
          subtitle: const Text('Hanya mengirim nama kota & data cuaca numerik tanpa identitas.'),
          value: consentGranted,
          onChanged: onConsentChanged,
        ),
        OutlinedButton.icon(
          onPressed: () async {
            await DatabaseService.instance.wipeAllUserData();
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Seluruh catatan lokal pengguna berhasil dihapus.')),
              );
            }
          },
          icon: const Icon(Icons.delete_forever, color: Colors.red),
          label: const Text('Reset & Hapus Semua Catatan Lokal'),
        ),
        const Divider(height: 28),
        const Text(
          'Nomor Darurat Resmi (Tersedia Offline)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const ListTile(
          leading: Icon(Icons.call),
          title: Text('Layanan Darurat Nasional'),
          subtitle: Text('112'),
        ),
        const ListTile(
          leading: Icon(Icons.call),
          title: Text('BASARNAS (Pencarian & Pertolongan)'),
          subtitle: Text('115'),
        ),
        const ListTile(
          leading: Icon(Icons.call),
          title: Text('BNPB (Penanggulangan Bencana)'),
          subtitle: Text('117'),
        ),
      ],
    );
  }
}