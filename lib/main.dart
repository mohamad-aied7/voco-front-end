import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'dart:io';

// 🚀 الرابط العالمي للسيرفر
const String BASE_URL = 'https://voco-api-5zqm.onrender.com/api';

// 🎨 الألوان
const Color kPrimaryColor = Color(0xFF4F46E5); // Indigo
const Color kSecondaryColor = Color(0xFF0EA5E9); // Sky Blue
const Color kAccentColor = Color(0xFFF43F5E); // Rose
const Color kBgColor = Color(0xFFF8FAFC);
const Color kCardColor = Colors.white;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyAppRoot());
}

class MyAppRoot extends StatelessWidget {
  const MyAppRoot({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Voco CRM',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: kBgColor,
        textTheme: GoogleFonts.cairoTextTheme(),
        colorScheme: ColorScheme.fromSeed(seedColor: kPrimaryColor, primary: kPrimaryColor),
        appBarTheme: const AppBarTheme(
          backgroundColor: kBgColor,
          elevation: 0,
          centerTitle: true,
          scrolledUnderElevation: 0,
        ),
        cardTheme: CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: Colors.grey.shade200),
          ),
          color: kCardColor,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.grey.shade100,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          prefixIconColor: kPrimaryColor,
        ),
      ),
      home: const AuthCheck(),
    );
  }
}

class AuthCheck extends StatefulWidget {
  const AuthCheck({super.key});
  @override
  State<AuthCheck> createState() => _AuthCheckState();
}
class _AuthCheckState extends State<AuthCheck> {
  @override
  void initState() { super.initState(); _checkLogin(); }
  void _checkLogin() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await Future.delayed(const Duration(milliseconds: 1500));
    if (prefs.getString('phone') != null) {
      if(mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainHome()));
    } else {
      if(mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
    }
  }
  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: CircularProgressIndicator(color: kPrimaryColor)));
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;

  Future<void> _login() async {
    setState(() => _loading = true);
    try {
      final res = await http.post(
        Uri.parse('$BASE_URL/login'),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"phone": _phoneCtrl.text, "password": _passCtrl.text})
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (data['success']) {
          SharedPreferences p = await SharedPreferences.getInstance();
          await p.setString('phone', _phoneCtrl.text);
          await p.setInt('user_id', int.parse(data['user']['id'].toString()));
          await p.setString('user_name', data['user']['name']);
          await p.setInt('balance', int.parse(data['user']['balance'].toString()));
          
          if (mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainHome()));
        } else {
           if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['message'] ?? 'خطأ'), backgroundColor: Colors.red));
        }
      } else {
         if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('خطأ السيرفر: ${res.statusCode}'), backgroundColor: Colors.orange));
      }
    } catch (e) {
       if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('فشل الاتصال: $e'), backgroundColor: Colors.red));
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(30),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text("مرحباً بك 👋", style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: kPrimaryColor)),
              const Text("سجل دخولك لبدء العمل", style: TextStyle(fontSize: 16, color: Colors.grey)),
              const SizedBox(height: 40),
              TextField(controller: _phoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: "رقم الهاتف", prefixIcon: Icon(Icons.phone_rounded))),
              const SizedBox(height: 20),
              TextField(controller: _passCtrl, obscureText: true, decoration: const InputDecoration(labelText: "كلمة المرور", prefixIcon: Icon(Icons.lock_rounded))),
              const SizedBox(height: 40),
              ElevatedButton(
                onPressed: _loading ? null : _login,
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 5,
                ),
                child: _loading ? const CircularProgressIndicator(color: Colors.white) : const Text("تسجيل الدخول", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              )
            ],
          ),
        ),
      ),
    );
  }
}

class MainHome extends StatefulWidget {
  const MainHome({super.key});
  @override
  State<MainHome> createState() => _MainHomeState();
}

class _MainHomeState extends State<MainHome> {
  int _idx = 0;
  final List<Widget> _pages = [const DashboardPage(), const HistoryPage(), const ProfilePage()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_idx],
      bottomNavigationBar: Container(
        margin: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 5))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(30),
          child: NavigationBar(
            height: 70,
            backgroundColor: Colors.white,
            elevation: 0,
            selectedIndex: _idx,
            onDestinationSelected: (i) => setState(() => _idx = i),
            indicatorColor: kPrimaryColor.withOpacity(0.1),
            labelBehavior: NavigationDestinationLabelBehavior.onlyShowSelected,
            destinations: const [
              NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard_rounded, color: kPrimaryColor), label: "الرئيسية"),
              NavigationDestination(icon: Icon(Icons.history_rounded), selectedIcon: Icon(Icons.history_rounded, color: kPrimaryColor), label: "السجل"),
              NavigationDestination(icon: Icon(Icons.person_outline_rounded), selectedIcon: Icon(Icons.person_rounded, color: kPrimaryColor), label: "حسابي"),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 🌍 صفحة الداشبورد
// ---------------------------------------------------------------------------
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}
class _DashboardPageState extends State<DashboardPage> {
  final MapController _mapCtrl = MapController();
  LatLng _pos = const LatLng(33.3128, 44.3615);
  bool _gotLoc = false;
  String _name = "User";
  List<Marker> _markers = [];

  // 🔑 مفتاح Mapbox
  final String _mapboxToken = 'pk.eyJ1IjoibW9oYW1hZDc4IiwiYSI6ImNtamloZGczdzBqZHMzZHNsZHgyd2E0dzIifQ.4ePAqoPWk8FnoiQh9VtctQ';
  final String _mapboxStyle = 'mapbox/satellite-streets-v12';

  @override
  void initState() { super.initState(); _loadUser(); _getLoc(); _fetchVisits(); }

  void _loadUser() async {
    SharedPreferences p = await SharedPreferences.getInstance();
    setState(() { _name = p.getString('user_name') ?? "User"; });
  }

  void _getLoc() async {
    await [Permission.location].request();
    try { Position p = await Geolocator.getCurrentPosition(); setState(() { _pos = LatLng(p.latitude, p.longitude); _gotLoc = true; }); _mapCtrl.move(_pos, 15); } catch (_) {}
  }

  void _fetchVisits() async {
    try {
      final res = await http.get(Uri.parse('$BASE_URL/visits'));
      if(res.statusCode == 200) {
        List d = jsonDecode(res.body)['data'];
        setState(() {
          _markers = d
              .where((v) => v['lat'] != null && v['lng'] != null) // حماية من القيم الفارغة
              .map((v) => Marker(
            point: LatLng(v['lat'], v['lng']),
            width: 45, height: 45,
            child: Container(
              decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 5)]),
              child: const Icon(Icons.place_rounded, color: kAccentColor, size: 30),
            )
          )).toList();
          if(_gotLoc) _markers.add(Marker(point: _pos, width: 60, height: 60, child: const Icon(Icons.my_location_rounded, color: kPrimaryColor, size: 40)));
        });
      }
    } catch (_) {}
  }

  void _openSmartRecorder() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const SmartVisitSheet(),
    ).then((_) => _fetchVisits());
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 1. الخريطة
        FlutterMap(
          mapController: _mapCtrl,
          options: MapOptions(initialCenter: _pos, initialZoom: 15.0),
          children: [
            TileLayer(
              urlTemplate: "https://api.mapbox.com/styles/v1/{id}/tiles/{z}/{x}/{y}?access_token={accessToken}",
              additionalOptions: {
                'accessToken': _mapboxToken,
                'id': _mapboxStyle,
              },
            ),
            MarkerLayer(markers: _markers)
          ],
        ),
        
        // 2. التدرج اللوني
        Positioned(
          top: 0, left: 0, right: 0, height: 150,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white.withOpacity(0.9), Colors.white.withOpacity(0.0)])
            ),
          ),
        ),

        // 3. الترحيب
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("صباح الخير 👋", style: TextStyle(fontSize: 14, color: Colors.grey[800])),
                Text(_name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.black)),
              ],
            ),
          ),
        ),

        // 4. زر تحديد الموقع
        Positioned(
          right: 20, 
          top: 130, 
          child: FloatingActionButton.small( 
            heroTag: "gps",
            onPressed: _getLoc,
            backgroundColor: Colors.white,
            elevation: 3,
            child: const Icon(Icons.gps_fixed, color: kPrimaryColor),
          ),
        ),

        // 5. زر التسجيل
        Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 30),
            child: GestureDetector(
              onTap: _openSmartRecorder,
              child: Container(
                height: 70, width: 220,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [kPrimaryColor, kSecondaryColor]),
                  borderRadius: BorderRadius.circular(35),
                  boxShadow: [BoxShadow(color: kPrimaryColor.withOpacity(0.5), blurRadius: 20, offset: const Offset(0, 10))]
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.mic, color: Colors.white, size: 30),
                    SizedBox(width: 10),
                    Text("تسجيل زيارة", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
          ),
        )
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 🎙️ واجهة التسجيل الذكية (باستخدام SpeechToText القديم)
// ---------------------------------------------------------------------------
class SmartVisitSheet extends StatefulWidget {
  const SmartVisitSheet({super.key});
  @override
  State<SmartVisitSheet> createState() => _SmartVisitSheetState();
}

class _SmartVisitSheetState extends State<SmartVisitSheet> with SingleTickerProviderStateMixin {
  late stt.SpeechToText _speech;
  bool _isListening = false;
  late AnimationController _animCtrl;

  // 🔄 متغيرات الاستماع المستمر (Loop Variables)
  String _savedText = ""; // النص القديم المحفوظ
  String _currentWords = ""; // النص الحالي الذي يقال الآن
  bool _manualStop = false; // هل المستخدم ضغط زر الايقاف؟

  final _custNameCtrl = TextEditingController();
  final _custPhoneCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  final _nextLocCtrl = TextEditingController();
    
  String? _selectedPlace;
  final List<String> _places = ['مطعم', 'كافيه', 'شركة', 'مكتب', 'بيت', 'محل', 'مول', 'مستشفى', 'حكومي', 'أخرى'];
  
  bool _interested = false;
  bool _hasNext = false;
  DateTime? _nextDate;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _animCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat(reverse: true);
    _initSpeech();
  }

  void _initSpeech() async {
    // تهيئة SpeechToText مرة واحدة
    await _speech.initialize(
      onStatus: _onStatus,
      onError: _onError,
      debugLogging: true,
    );
  }

  // 🔥 دالة الحالة: هنا يكمن سر التسجيل المستمر
  void _onStatus(String status) {
    print('🔄 Status: $status');
    
    // إذا انتهى التسجيل أو توقف، والسبب ليس ضغط المستخدم على زر الإيقاف
    if ((status == 'done' || status == 'notListening') && !_manualStop) {
      
      // نحفظ الكلام الحالي في المخزن الدائم
      if (_currentWords.isNotEmpty) {
        _savedText = "$_savedText $_currentWords".trim();
        _currentWords = "";
        _noteCtrl.text = _savedText; // تحديث الواجهة
      }
      
      // نبقي حالة الواجهة "يستمع"
      if(mounted) setState(() => _isListening = true);

      // نعيد تشغيل المايك فوراً (Loop)
      Future.delayed(const Duration(milliseconds: 50), () {
        _startListening();
      });

    } else if (_manualStop) {
      // إذا كان الإيقاف يدوياً، نوقف كل شيء
      if(mounted) setState(() => _isListening = false);
    }
  }

  void _onError(val) {
    print('⚠️ Error: ${val.errorMsg}');
    // في حال حدوث خطأ عابر، نعيد التشغيل إذا لم يكن الإيقاف يدوياً
    if (!_manualStop && val.errorMsg != 'error_busy') {
       if (_currentWords.isNotEmpty) {
         _savedText = "$_savedText $_currentWords".trim();
         _currentWords = "";
       }
       Future.delayed(const Duration(milliseconds: 100), () {
         _startListening();
       });
    }
  }

  @override
  void dispose() {
    _manualStop = true; // نمنع إعادة التشغيل عند الخروج
    _speech.stop();
    _animCtrl.dispose();
    super.dispose();
  }

  void _processText(String newText) {
    if (!mounted) return;
    _currentWords = newText;
    
    // دمج النص القديم مع الجديد
    String fullText = "$_savedText $_currentWords".trim();
   
    setState(() {
      _noteCtrl.text = fullText;

      String t = fullText.toLowerCase();
      t = t.replaceAll("أ", "ا").replaceAll("إ", "ا").replaceAll("آ", "ا").replaceAll("ة", "ه");

      // 1. Phone Logic
      String cleanTextForPhone = t.replaceAll(RegExp(r'[^0-9]'), '');
      if (cleanTextForPhone.contains("07")) {
         int index = cleanTextForPhone.indexOf("07");
         if (index + 11 <= cleanTextForPhone.length) {
            _custPhoneCtrl.text = cleanTextForPhone.substring(index, index + 11);
         }
      }

      // 2. Place Logic
      if(t.contains("مطعم") || t.contains("اكل") || t.contains("غدا") || t.contains("عشا")) _selectedPlace = "مطعم";
      else if(t.contains("كافيه") || t.contains("كهوه") || t.contains("قهوه") || t.contains("كوفي")) _selectedPlace = "كافيه";
      else if(t.contains("شركه") || t.contains("مقر")) _selectedPlace = "شركة";
      else if(t.contains("مكتب")) _selectedPlace = "مكتب";
      else if(t.contains("بيت") || t.contains("منزل")) _selectedPlace = "بيت";
      else if(t.contains("محل") || t.contains("سوق") || t.contains("ماركت")) _selectedPlace = "محل";
      else if(t.contains("مول")) _selectedPlace = "مول";
      else if(t.contains("مستشفى") || t.contains("دكتور") || t.contains("عياده") || t.contains("صيدليه")) _selectedPlace = "مستشفى";
      else if(t.contains("دائره") || t.contains("وزاره") || t.contains("حكوم")) _selectedPlace = "حكومي";
      
      // 3. Interest Logic
      if(t.contains("غير مهتم") || t.contains("مو مهتم") || t.contains("ما مهتم") || t.contains("رفض") || t.contains("ما يريد") || t.contains("غالي") || t.contains("مو زين") || t.contains("ما عجب")) {
        _interested = false;
      }
      else if (t.contains("مهتم") || t.contains("عجب") || t.contains("يريد") || t.contains("وافق") || t.contains("تمام") || t.contains("زين") || t.contains("اقتنع")) {
        _interested = true;
      }

      // 4. Date Logic
      DateTime now = DateTime.now();
      bool dateFound = false;

      if(t.contains("باجر") || t.contains("بأجر") || t.contains("باكر") || t.contains("غدا") || t.contains("بكرا")) {
         _nextDate = DateTime(now.year, now.month, now.day + 1, 10, 0);
         dateFound = true;
      }
      else if (t.contains("عقب") || t.contains("بعد يومين") || t.contains("بعد باجر")) {
         _nextDate = DateTime(now.year, now.month, now.day + 2, 10, 0);
         dateFound = true;
      }
      else if (t.contains("اسبوع") || t.contains("الاسبوع")) {
         _nextDate = DateTime(now.year, now.month, now.day + 7, 10, 0);
         dateFound = true;
      }
      else if (t.contains("شهر") || t.contains("الشهر")) {
         _nextDate = DateTime(now.year, now.month + 1, now.day, 10, 0);
         dateFound = true;
      }

      if(dateFound || t.contains("موعد قادم") || t.contains("زيارة ثانية") || t.contains("نتشاوف مرة لخ")) {
        _hasNext = true;
      }

      // 5. Name Logic
      List<String> nameTriggers = ["ويا", "مع", "يم", "عند", "الزبون", "عميل", "اسمه"];
      List<String> words = fullText.split(" ");
      
      for (int i = 0; i < words.length; i++) {
        if (nameTriggers.contains(words[i]) && i + 1 < words.length) {
           String possibleName = words[i+1];
           if (i + 2 < words.length) possibleName += " " + words[i+2];
           _custNameCtrl.text = possibleName;
           break;
        }
      }
    });
  }

  void _startListening() {
    print("🔊 Starting Listen (Live Time)...");
    _speech.listen(
      localeId: 'ar-IQ',
      onResult: (v) => _processText(v.recognizedWords),
      listenMode: stt.ListenMode.dictation,
      // نزيد الوقت لأقصى حد
      pauseFor: const Duration(seconds: 60),
      listenFor: const Duration(hours: 5), // وقت طويل جداً
      cancelOnError: false,
      partialResults: true,
    );
    // تأكيد تحديث الواجهة
    if(mounted) setState(() => _isListening = true);
  }

  void _toggleListen() async {
    if(!_isListening) {
      // --- START ---
      _manualStop = false; // تصفير زر الإيقاف
      
      // Initialize if not already available
      bool available = await _speech.initialize(onStatus: _onStatus, onError: _onError);
      
      if(available) {
        if(_noteCtrl.text.isNotEmpty && _savedText.isEmpty) {
           _savedText = _noteCtrl.text;
        }
        _startListening();
      } else {
        print("❌ Speech init failed");
      }
    } else {
      // --- STOP ---
      _manualStop = true; // المستخدم هو من أوقف التسجيل
      if(mounted) setState(() => _isListening = false);
      
      await _speech.stop();
      
      // حفظ نهائي
      if (_currentWords.isNotEmpty) {
        _savedText = "$_savedText $_currentWords".trim();
        _currentWords = "";
        _noteCtrl.text = _savedText;
      }
    }
  }

  void _save() async {
    if(_custNameCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('يرجى ذكر اسم العميل!'), backgroundColor: Colors.orange));
      return;
    }
    setState(() => _loading = true);
    try {
      SharedPreferences p = await SharedPreferences.getInstance();
      Position pos = await Geolocator.getCurrentPosition();
      
      final body = jsonEncode({
        "user_id": p.getInt('user_id'),
        "rep_name": p.getString('user_name'),
        "rep_phone": p.getString('phone'),
        "customer_name": _custNameCtrl.text,
        "customer_phone": _custPhoneCtrl.text,
        "place_type": _selectedPlace ?? "أخرى",
        "voice_text": _noteCtrl.text,
        "is_interested": _interested,
        "has_next_meeting": _hasNext,
        "next_meeting_date": _nextDate?.toIso8601String(),
        "next_meeting_location": _nextLocCtrl.text.isEmpty ? _selectedPlace : _nextLocCtrl.text,
        "lat": pos.latitude,
        "lng": pos.longitude
      });

      final res = await http.post(Uri.parse('$BASE_URL/visits'), headers: {"Content-Type": "application/json"}, body: body);
      if(res.statusCode == 200) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ عاشت ايدك، تم الحفظ!'), backgroundColor: Colors.green));
      }
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('فشل الحفظ، تأكد من النت'), backgroundColor: Colors.red));
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: Container(width: 50, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)))),
          const SizedBox(height: 20),
          
          GestureDetector(
            onTap: _toggleListen,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: 80, width: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isListening ? kAccentColor : Colors.grey[100],
                  boxShadow: _isListening ? [BoxShadow(color: kAccentColor.withOpacity(0.4), blurRadius: 20, spreadRadius: 5)] : [],
                ),
                child: Icon(_isListening ? Icons.stop_rounded : Icons.mic_rounded, color: _isListening ? Colors.white : kPrimaryColor, size: 40),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Center(child: Text(_isListening ? "اسمعك... (سولف براحتك)" : "اضغط لبدء التسجيل", style: TextStyle(color: _isListening ? kAccentColor : Colors.grey, fontWeight: FontWeight.bold))),
          const SizedBox(height: 20),

          Row(children: [
            Expanded(child: TextField(controller: _custNameCtrl, decoration: const InputDecoration(labelText: "اسم العميل", prefixIcon: Icon(Icons.store_rounded)))),
            const SizedBox(width: 10),
            Expanded(child: TextField(controller: _custPhoneCtrl, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: "الهاتف", prefixIcon: Icon(Icons.phone_rounded)))),
          ]),
          const SizedBox(height: 15),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _places.map((p) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(p),
                  selected: _selectedPlace == p,
                  selectedColor: kPrimaryColor.withOpacity(0.2),
                  onSelected: (v) => setState(() => _selectedPlace = v ? p : null),
                ),
              )).toList(),
            ),
          ),
          const SizedBox(height: 15),

          TextField(controller: _noteCtrl, maxLines: 2, decoration: const InputDecoration(labelText: "النص الكامل", prefixIcon: Icon(Icons.text_fields_rounded))),
          
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: CheckboxListTile(title: const Text("مهتم؟"), value: _interested, activeColor: Colors.green, onChanged: (v) => setState(() => _interested = v!))),
              Expanded(child: CheckboxListTile(title: const Text("موعد قادم؟"), value: _hasNext, onChanged: (v) => setState(() => _hasNext = v!))),
            ],
          ),

          if(_hasNext) ...[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.blue.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                child: Row(
                  children: [
                    const Icon(Icons.access_time_filled, color: kPrimaryColor),
                    const SizedBox(width: 10),
                    Text(_nextDate == null ? "حدد التاريخ (كول: باجر/الاسبوع الجاي)" : "تم التحديد: ${_nextDate!.day}/${_nextDate!.month} سـ ${_nextDate!.hour}:00", style: const TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
              const SizedBox(height: 10),
          ],

          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _loading ? null : _save,
            style: ElevatedButton.styleFrom(backgroundColor: kPrimaryColor, foregroundColor: Colors.white, padding: const EdgeInsets.all(16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
            child: _loading ? const CircularProgressIndicator(color: Colors.white) : const Text("حفظ الزيارة ✅", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }
}

// 📜 صفحة السجل
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});
  @override
  State<HistoryPage> createState() => _HistoryPageState();
}
class _HistoryPageState extends State<HistoryPage> {
  List _visits = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try {
      final res = await http.get(Uri.parse('$BASE_URL/visits'));
      if(res.statusCode == 200) { if(mounted) setState(() { _visits = jsonDecode(res.body)['data']; _loading = false; }); }
    } catch (_) { if(mounted) setState(() => _loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("سجل الزيارات 📜")),
      body: _loading ? const Center(child: CircularProgressIndicator()) : ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: _visits.length,
        itemBuilder: (ctx, i) {
          final item = _visits[_visits.length - 1 - i];
          bool isInterested = item['is_interested'] == true;
          return Container(
            margin: const EdgeInsets.only(bottom: 15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: isInterested ? Colors.green.withOpacity(0.3) : Colors.grey.withOpacity(0.2)),
              boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 5))]
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(children: [
                        Icon(Icons.store_rounded, color: isInterested ? Colors.green : Colors.grey),
                        const SizedBox(width: 8),
                        Text(item['customer_name'] ?? "بدون اسم", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ]),
                      if(item['place_type'] != null)
                        Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: Colors.blue[50], borderRadius: BorderRadius.circular(8)), child: Text(item['place_type'], style: const TextStyle(fontSize: 10, color: Colors.blue)))
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(item['voice_text'] ?? "", style: TextStyle(color: Colors.grey[600], fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_fmtDate(item['created_at']), style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                      if(item['has_next_meeting'] == true) const Icon(Icons.event_available_rounded, color: Colors.orange, size: 18)
                    ],
                  )
                ],
              ),
            ),
          );
        },
      ),
    );
  }
  String _fmtDate(String? d) {
    if(d == null) return "";
    try { DateTime dt = DateTime.parse(d).toLocal(); return "${dt.day}/${dt.month} ${dt.hour}:${dt.minute}"; } catch(_){ return ""; }
  }
}

// 👤 صفحة الحساب
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("الملف الشخصي ⚙️")),
      body: FutureBuilder(
        future: SharedPreferences.getInstance(),
        builder: (ctx, snap) {
          if(!snap.hasData) return const SizedBox();
          var p = snap.data!;
          int balance = p.getInt('balance') ?? 0;
          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const CircleAvatar(radius: 50, backgroundColor: kPrimaryColor, child: Icon(Icons.person, size: 50, color: Colors.white)),
                const SizedBox(height: 15),
                Text(p.getString('user_name')??"", style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                Text(p.getString('phone')??"", style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 30),

                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [kPrimaryColor, kSecondaryColor], begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: kPrimaryColor.withOpacity(0.4), blurRadius: 15, offset: const Offset(0, 8))]
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("رصيد النقاط", style: TextStyle(color: Colors.white70, fontSize: 14)),
                          SizedBox(height: 5),
                          Text("المحفظة النشطة", style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w300)),
                        ],
                      ),
                      Text("$balance", style: const TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                const SizedBox(height: 30),

                ListTile(
                  tileColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  leading: const Icon(Icons.logout, color: Colors.red),
                  title: const Text("تسجيل خروج", style: TextStyle(color: Colors.red)),
                  onTap: () { p.clear(); Navigator.pushAndRemoveUntil(context, MaterialPageRoute(builder: (_)=>const LoginScreen()), (r)=>false); },
                )
              ],
            ),
          );
        },
      ),
    );
  }
}