import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:workmanager/workmanager.dart';
import 'app.dart';
import 'services/auth_service.dart';
import 'services/firestore_service.dart';
import 'services/cache_service.dart';
import 'services/connectivity_service.dart';

void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) {
    // Background sync tasks
    switch (task) {
      case 'cache_cleanup':
        CacheService.clearCache();
        break;
      case 'data_refresh':
      // Refresh essential data in background
        break;
    }
    return Future.value(true);
  });
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  await CacheService.init();
  await CacheService.preloadEssentialData();

  // Initialize background tasks
  Workmanager().initialize(
    callbackDispatcher,
    isInDebugMode: false,
  );

  // Register periodic background tasks
  Workmanager().registerPeriodicTask(
    "1",
    "cache_cleanup",
    frequency: const Duration(hours: 24),
  );

  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider(create: (_) => ConnectivityService()),
        Provider(create: (_) => FirestoreService()),
      ],
      child: MaterialApp(
        title: 'Tapsagoi FC',
        theme: ThemeData(
          primarySwatch: Colors.blue,
          primaryColor: Color(0xFF007BFF),
          colorScheme: ColorScheme.light(
            primary: Color(0xFF007BFF),
            secondary: Colors.green,
          ),
          fontFamily: 'Arial',
          appBarTheme: AppBarTheme(
            backgroundColor: Color(0xFF007BFF),
            elevation: 0,
            centerTitle: true,
          ),
          // PWA-specific theming
          useMaterial3: true,
        ),
        home: App(),
        debugShowCheckedModeBanner: false,
        // PWA configuration
        builder: (context, child) {
          return Banner(
            location: BannerLocation.topStart,
            message: "PWA",
            color: Colors.green.withOpacity(0.6),
            textStyle: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12.0,
              letterSpacing: 1.0,
            ),
            textDirection: TextDirection.ltr,
            child: child!,
          );
        },
      ),
    );
  }
}