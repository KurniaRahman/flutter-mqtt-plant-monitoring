// lib/screens/settings_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/mqtt_provider.dart';
import '../main.dart'; 

class SettingsScreen extends StatefulWidget {
  @override
  _SettingsScreenState createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _hostController = TextEditingController();
  final _portController = TextEditingController();
  final _userController = TextEditingController();
  final _passController = TextEditingController();
  
  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  void _loadSavedCredentials() async {
    final mqttProvider = Provider.of<MqttProvider>(context, listen: false);
    final creds = await mqttProvider.getCredentials();
    
    _hostController.text = creds['host']; 
    _portController.text = creds['port'].toString(); 
    _userController.text = creds['username'];
    _passController.text = creds['password'];
  }

  void _connectToBroker(MqttProvider provider) async {
    final host = _hostController.text;
    final port = int.tryParse(_portController.text) ?? 1883;
    final user = _userController.text;
    final pass = _passController.text;

    await provider.saveCredentials(host, port, user, pass);
    await provider.connect(host, port, user, pass);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<MqttProvider>(
      builder: (context, provider, child) {
        bool isConnected = provider.connectionState == MqttCurrentConnectionState.CONNECTED;
        
        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: ListView(
            children: [
              Card(child: ListTile(leading: Icon(Icons.circle, color: isConnected ? secondaryGreen : Colors.red),title: const Text('Connection Status'),subtitle: Text(provider.connectionState.toString().split('.').last))),
              const SizedBox(height: 10),
              TextFormField(controller: _hostController, decoration: const InputDecoration(labelText: 'Broker Host/IP')),
              TextFormField(controller: _portController, decoration: const InputDecoration(labelText: 'Port (e.g., 1883)'), keyboardType: TextInputType.number,),
              TextFormField(controller: _userController, decoration: const InputDecoration(labelText: 'Username')),
              TextFormField(controller: _passController, decoration: const InputDecoration(labelText: 'Password'), obscureText: true),

              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: isConnected 
                    ? () => provider.client?.disconnect()
                    : () => _connectToBroker(provider),
                child: Text(isConnected ? 'DISCONNECT' : 'SAVE & CONNECT'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: isConnected ? Colors.redAccent : secondaryGreen,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  elevation: 5,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}