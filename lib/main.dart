import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Color(0xFF0B5D56),
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFFF3F7F5),
    systemNavigationBarIconBrightness: Brightness.dark,
  ));
  runApp(const AshtiAnhafApp());
}

class AshtiAnhafApp extends StatelessWidget {
  const AshtiAnhafApp({super.key});

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF0B5D56);
    return MaterialApp(
      title: 'اشتي أنحف',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: seed),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF3F7F5),
      ),
      home: const AppHome(),
    );
  }
}

class AppHome extends StatefulWidget {
  const AppHome({super.key});

  @override
  State<AppHome> createState() => _AppHomeState();
}

class _AppHomeState extends State<AppHome> {
  late final WebViewController _controller;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFFF3F7F5))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) setState(() {
              _loading = true;
              _error = null;
            });
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame == true && mounted) {
              setState(() {
                _loading = false;
                _error = 'تعذر فتح التطبيق. تحقق من ملفات التطبيق ثم أعد المحاولة.';
              });
            }
          },
        ),
      )
      ..loadFlutterAsset('assets/app/index.html').catchError((Object error) {
        if (mounted) setState(() {
          _loading = false;
          _error = 'تعذر تحميل واجهة التطبيق: $error';
        });
      });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        top: false,
        bottom: false,
        child: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_loading)
              const ColoredBox(
                color: Color(0xFFF3F7F5),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: Color(0xFF0B5D56)),
                      SizedBox(height: 14),
                      Text('جاري تجهيز رحلتك الصحية…',
                          style: TextStyle(color: Color(0xFF31534D))),
                    ],
                  ),
                ),
              ),
            if (_error != null)
              ColoredBox(
                color: const Color(0xFFF3F7F5),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline,
                            size: 44, color: Color(0xFFB44949)),
                        const SizedBox(height: 12),
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () {
                            setState(() {
                              _error = null;
                              _loading = true;
                            });
                            _controller.loadFlutterAsset('assets/app/index.html');
                          },
                          child: const Text('إعادة المحاولة'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
