import 'dart:convert';
import 'package:http/http.dart' as http;

class GeminiService {
  // API Key disisipkan saat menjalankan perintah flutter run --dart-define=GEMINI_API_KEY=...
  static const String _apiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );

  static const String systemPrompt = '''
Anda adalah Asisten Kesiapsiagaan Banjir dan Cuaca Ekstrem pada aplikasi SiagaCuaca.
TUGAS: Berikan panduan langkah mitigasi praktis, singkat, dan terstruktur (maksimal 4 poin) berdasarkan kondisi cuaca wilayah pengguna.
BATASAN KETAT (GUARDRAIL):
1. DILARANG memberikan diagnosis medis, resep obat, atau instruksi kelistrikan berbahaya.
2. DILARANG mengarang status evakuasi resmi. Selalu ingatkan pengguna untuk mematuhi arahan BPBD, BMKG, dan BNPB setempat.
3. Tolak dengan sopan pertanyaan di luar topik cuaca, banjir, dan keselamatan darurat.
4. Gunakan Bahasa Indonesia yang tenang, jelas, dan mudah dipahami.
''';

  // Filter kata kunci lokal sebelum permintaan keluar dari perangkat (Pre-Guardrail)
  static String? validateInputGuardrail(String userQuery) {
    final lower = userQuery.toLowerCase();
    const blockedKeywords = [
      'obat',
      'dosis',
      'diagnosa',
      'penyakit',
      'hack',
      'retas',
      'bom',
      'bunuh',
    ];
    for (final word in blockedKeywords) {
      if (lower.contains(word)) {
        return 'Permintaan ditolak oleh sistem keamanan: Asisten ini hanya memberikan panduan kesiapsiagaan cuaca dan banjir, bukan konsultasi medis atau topik berisiko. Untuk keadaan darurat medis, segera hubungi 112 atau fasilitas kesehatan terdekat.';
      }
    }
    return null;
  }

  static Future<String> askMitigationAdvice({
    required String city,
    required double precipitation,
    required double windSpeed,
    required String riskLevel,
    required String userQuestion,
  }) async {
    final blockedMessage = validateInputGuardrail(userQuestion);
    if (blockedMessage != null) return blockedMessage;

    const disclaimer =
        '\n\n⚠️ Peringatan: Informasi ini adalah panduan kesiapsiagaan berbasis AI dan BUKAN pengganti peringatan dini resmi BMKG/BNPB. Hubungi 112 jika dalam kondisi darurat.';

    // Mode simulasi terstruktur apabila API key belum dimasukkan saat pengujian lab
    if (_apiKey.isEmpty) {
      await Future.delayed(const Duration(milliseconds: 500));
      return 'Panduan Mitigasi untuk wilayah $city ($riskLevel):\n'
          '1. Amankan dokumen penting dan perangkat elektronik ke tempat tinggi yang kedap air.\n'
          '2. Periksa saluran drainase di sekitar tempat tinggal agar tidak tersumbat sampah.\n'
          '3. Hindari melintasi genangan air yang arusnya tidak terlihat atau berdekatan dengan tiang listrik.\n'
          '4. Pantau terus peringatan dini resmi dari BMKG dan BPBD setempat.'
          '$disclaimer';
    }

    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$_apiKey',
    );

    // Prinsip Data Minimization: hanya mengirim nama kota umum & angka cuaca tanpa identitas pribadi
    final sanitizedPrompt = '''
$systemPrompt

Konteks Cuaca Wilayah (Anonim):
- Kota/Wilayah: $city
- Curah Hujan Saat Ini: $precipitation mm
- Kecepatan Angin: $windSpeed km/j
- Status Risiko: $riskLevel

Pertanyaan Pengguna: "$userQuestion"
''';

    final response = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'contents': [
              {
                'parts': [
                  {'text': sanitizedPrompt}
                ]
              }
            ],
            'generationConfig': {
              'temperature': 0.3,
              'maxOutputTokens': 350,
            }
          }),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('Gagal menghubungi layanan AI (Kode: ${response.statusCode})');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = data['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      return 'Asisten AI tidak dapat memproses permintaan ini. Silakan ajukan pertanyaan seputar kesiapsiagaan banjir.$disclaimer';
    }

    final text = candidates[0]['content']['parts'][0]['text'] as String;
    return '$text$disclaimer';
  }
}