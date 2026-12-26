import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'services/notification_service.dart';
import 'services/storage_service.dart';
import 'state/prayer_controller.dart';
import 'ui/screens/first_launch_setup_screen.dart';
import 'ui/screens/home_screen.dart';
import 'ui/theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Dark navigation bar and status bar
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: MinarTheme.midnightBottom,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  // Initialize offline storage & local notifications
  final storage = await StorageService.init();
  try {
    final notifications = NotificationService();
    await notifications.init();
  } catch (e) {
    debugPrint('Notifications init note: $e');
  }

  final controller = PrayerController(storage);

  runApp(MinarApp(controller: controller));
}

class MinarApp extends StatefulWidget {
  final PrayerController controller;

  const MinarApp({super.key, required this.controller});

  @override
  State<MinarApp> createState() => _MinarAppState();
}

class _MinarAppState extends State<MinarApp> {
  late String _fontFamily;
  late String _appTheme;
  late String _appAccent;
  late bool _onboardingCompleted;

  @override
  void initState() {
    super.initState();
    _syncSnapshot();
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant MinarApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      _syncSnapshot();
      widget.controller.addListener(_onControllerChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _syncSnapshot() {
    final c = widget.controller;
    _fontFamily = c.fontFamily;
    _appTheme = c.appTheme;
    _appAccent = c.appAccent;
    _onboardingCompleted = c.onboardingCompleted;
  }

  void _onControllerChanged() {
    final c = widget.controller;
    if (c.fontFamily != _fontFamily ||
        c.appTheme != _appTheme ||
        c.appAccent != _appAccent ||
        c.onboardingCompleted != _onboardingCompleted) {
      setState(_syncSnapshot);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Minar',
      debugShowCheckedModeBanner: false,
      theme: MinarTheme.darkTheme(_fontFamily),
      home: _onboardingCompleted
          ? HomeScreen(controller: widget.controller)
          : FirstLaunchSetupScreen(controller: widget.controller),
    );
  }
}
