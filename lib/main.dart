// lib/main.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'dart:io';

import 'providers/mqtt_provider.dart';
import 'providers/database_provider.dart';
import 'screens/control_screen.dart';
import 'screens/history_screen.dart';
import 'screens/settings_screen.dart';

// --- DEFINISI WARNA KUSTOM ---
const Color primaryBlue = Color(0xFF4FC3F7);
const Color secondaryGreen = Color(0xFFA5D6A7);
const Color backgroundWhite = Color(0xFFF5F5F5);
const Color shadowColor = Color(0x33000000); 

void main() {
  WidgetsFlutterBinding.ensureInitialized(); 

  // --- SOLUSI ERROR DATABASE DESKTOP ---
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }
  // ------------------------------------
  
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => DatabaseProvider()),
        ChangeNotifierProxyProvider<DatabaseProvider, MqttProvider>(
          create: (context) => MqttProvider(Provider.of<DatabaseProvider>(context, listen: false)),
          update: (context, dbProvider, mqttProvider) => MqttProvider(dbProvider),
        ),
      ],
      child: MaterialApp(
        title: 'MQTT Monitor & Control',
        theme: ThemeData(
          primaryColor: primaryBlue,
          scaffoldBackgroundColor: backgroundWhite,
          fontFamily: 'Roboto',
          appBarTheme: const AppBarTheme(
            color: primaryBlue,
            elevation: 0,
            titleTextStyle: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
          ),
          // --- FIX ERROR CARDTHEME ---
          cardTheme: const CardThemeData( 
            color: Colors.white,
            elevation: 8,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(15))),
            shadowColor: shadowColor,
            margin: EdgeInsets.symmetric(vertical: 8, horizontal: 10),
          ),
          // --------------------------
          bottomNavigationBarTheme: BottomNavigationBarThemeData(
            selectedItemColor: primaryBlue,
            unselectedItemColor: Colors.grey[600],
            backgroundColor: Colors.white,
            elevation: 10,
          ),
          colorScheme: ColorScheme.fromSwatch(primarySwatch: Colors.blue).copyWith(secondary: secondaryGreen),
        ),
        home: MainScreen(),
      ),
    );
  }
}

class MainScreen extends StatefulWidget {
  @override
  _MainScreenState createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    ControlScreen(), 
    HistoryScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MQTT Monitor & Control'),
      ),
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Control'),
          BottomNavigationBarItem(icon: Icon(Icons.history), label: 'History'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'Settings'),
        ],
      ),
    );
  }
}