// lib/providers/mqtt_provider.dart
import 'package:flutter/material.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'database_provider.dart';
import '../models/sensor_data.dart';

// Topik default (Gunakan NIM Anda)
const String _defaultNim = '43323005'; 
String _ledTopic = 'polines/$_defaultNim/data/led'; 
String _tempTopic = 'polines/$_defaultNim/data/sensor/suhu'; 
String _humidityTopic = 'polines/$_defaultNim/data/sensor/humidity'; 

// Enum untuk Status Koneksi
enum MqttCurrentConnectionState { 
  CONNECTED, 
  DISCONNECTED, 
  CONNECTING, 
  ERROR_AUTH_FAIL, 
  ERROR_CONNECTION_FAIL, 
  IDLE 
}

class MqttProvider with ChangeNotifier {
  MqttServerClient? client;
  MqttCurrentConnectionState connectionState = MqttCurrentConnectionState.IDLE;
  
  double currentTemperature = 0.0;
  double currentHumidity = 0.0;
  
  final DatabaseProvider databaseProvider;

  MqttProvider(this.databaseProvider);

  // --- Konfigurasi dan Koneksi ---
  Future<void> connect(String host, int port, String username, String password) async {
    connectionState = MqttCurrentConnectionState.CONNECTING;
    notifyListeners();
    
    // Inisialisasi Klien dengan Client ID unik
    client = MqttServerClient(host, 'flutter_emqx_${DateTime.now().millisecondsSinceEpoch}');
    client!.port = port;
    client!.keepAlivePeriod = 60; // Ditingkatkan untuk stabilitas
    client!.onConnected = onConnected;
    client!.onDisconnected = onDisconnected;
    client!.onSubscribeFail = onSubscribeFail;
    client!.onAutoReconnect = onConnecting;
    
    // Pesan Koneksi dengan Autentikasi
    final connMess = MqttConnectMessage()
        .withClientIdentifier('flutter_emqx_${DateTime.now().millisecondsSinceEpoch}') 
        .authenticateAs(username, password)
        .startClean() // Sesi bersih
        .withWillQos(MqttQos.atLeastOnce);
    client!.connectionMessage = connMess;

    try {
      await client!.connect();
    } catch (e) {
      print('MQTT EXCEPTION: $e');
      connectionState = MqttCurrentConnectionState.ERROR_CONNECTION_FAIL;
      client!.disconnect();
      notifyListeners();
    }
  }

  // --- Callback Status Koneksi ---
  void onConnecting() { connectionState = MqttCurrentConnectionState.CONNECTING; notifyListeners(); }
  
  void onConnected() {
    connectionState = MqttCurrentConnectionState.CONNECTED;
    notifyListeners();

    // Subscribe ke topik sensor saat koneksi berhasil
    client!.subscribe(_tempTopic, MqttQos.atMostOnce);
    client!.subscribe(_humidityTopic, MqttQos.atMostOnce);

    // Listener untuk menerima pesan
    client!.updates!.listen((List<MqttReceivedMessage<MqttMessage>> c) {
      final MqttPublishMessage recMess = c[0].payload as MqttPublishMessage;
      final payload = MqttPublishPayload.bytesToStringAsString(recMess.payload.message);
      final topic = c[0].topic;
      
      _handleIncomingMessage(topic, payload);
    });
  }

  void onDisconnected() { connectionState = MqttCurrentConnectionState.DISCONNECTED; notifyListeners(); }
  
  void onSubscribeFail(String topic) => print('Failed to subscribe $topic');

  // --- Handler Pesan Masuk ---
  void _handleIncomingMessage(String topic, String payload) {
    double? value = double.tryParse(payload);
    if (value == null) return;

    // Update real-time UI
    if (topic == _tempTopic) { currentTemperature = value; } 
    else if (topic == _humidityTopic) { currentHumidity = value; } 
    else { return; }

    // Simpan data ke database
    databaseProvider.insertSensorData(
      SensorData(
        timestamp: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        temperature: currentTemperature,
        humidity: currentHumidity,
      ),
    );
    notifyListeners(); // Update Control Screen
  }

  // --- Publikasi Pesan (Kontrol LED) ---
  void publishLedCommand(bool status) {
    if (connectionState != MqttCurrentConnectionState.CONNECTED) return;

    final String payload = status ? '1' : '0'; 
    final builder = MqttClientPayloadBuilder();
    builder.addString(payload);

    client!.publishMessage(_ledTopic, MqttQos.atLeastOnce, builder.payload!);
  }
  
  // --- Manajemen Kredensial & Topik (Integrasi SettingsScreen) ---

  // Metode untuk mengupdate topik berdasarkan NIM baru
  void updateTopics(String nim) {
    // Gunakan default jika input NIM kosong
    if (nim.isEmpty) nim = _defaultNim; 
    
    _ledTopic = 'polines/$nim/data/led';
    _tempTopic = 'polines/$nim/data/sensor/suhu';
    _humidityTopic = 'polines/$nim/data/sensor/humidity';
    
    // Simpan NIM yang digunakan
    SharedPreferences.getInstance().then((prefs) => prefs.setString('nim', nim));
    print('Topics updated to use: $nim');
  }

  // Metode untuk mendapatkan NIM yang tersimpan
  Future<String> getSavedNim() async {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('nim') ?? _defaultNim;
  }
  
  // Simpan Kredensial
  Future<void> saveCredentials(String host, int port, String user, String pass) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('host', host);
    await prefs.setInt('port', port);
    await prefs.setString('username', user);
    await prefs.setString('password', pass);
  }

  // Menggunakan kredensial EMQX sebagai default
  Future<Map<String, dynamic>> getCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'host': prefs.getString('host') ?? 'broker.emqx.io', 
      'port': prefs.getInt('port') ?? 1883,
      'username': prefs.getString('username') ?? 'emqx', 
      'password': prefs.getString('password') ?? 'public', 
    };
  }
}