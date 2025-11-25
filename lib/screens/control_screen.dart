// lib/screens/control_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/mqtt_provider.dart';
import '../main.dart'; 

class ControlScreen extends StatefulWidget {
  @override
  _ControlScreenState createState() => _ControlScreenState();
}

class _ControlScreenState extends State<ControlScreen> {
  bool isLedOn = false;

  Widget _buildGradientCard({required Widget child, required List<Color> colors}) {
    // ... (Container BoxDecoration for 3D effect)
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
        boxShadow: const [BoxShadow(color: shadowColor, blurRadius: 10, offset: Offset(0, 5))],
      ),
      padding: const EdgeInsets.all(16),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<MqttProvider>(
      builder: (context, provider, child) {
        final isConnected = provider.connectionState == MqttCurrentConnectionState.CONNECTED;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Card(child: ListTile(leading: Icon(Icons.circle, color: isConnected ? secondaryGreen : Colors.red),title: const Text('System Status'),subtitle: Text(provider.connectionState.toString().split('.').last))),
              const SizedBox(height: 25),
              
              Text('Device Control', style: Theme.of(context).textTheme.headlineSmall),
              _buildGradientCard(
                colors: [primaryBlue.withOpacity(0.8), primaryBlue],
                child: SwitchListTile(
                  title: const Text('ESP32 LED', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  value: isLedOn,
                  onChanged: (bool value) {
                    setState(() { isLedOn = value; });
                    provider.publishLedCommand(value); 
                  },
                  activeColor: secondaryGreen,
                  inactiveTrackColor: Colors.grey[400],
                ),
              ),

              const SizedBox(height: 10),
              
              Text('Real-time Sensor Data', style: Theme.of(context).textTheme.headlineSmall),
              
              _buildGradientCard(
                colors: const [Color(0xFFFFCC80), Color(0xFFFF8A65)], 
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Icon(Icons.thermostat, color: Colors.white, size: 40),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        const Text('Temperature', style: TextStyle(color: Colors.white, fontSize: 16)),
                        Text('${provider.currentTemperature.toStringAsFixed(1)} °C', style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
              ),
              
              _buildGradientCard(
                colors: const [Color(0xFF81D4FA), Color(0xFF4DB6AC)],
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Icon(Icons.water_drop, color: Colors.white, size: 40),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        const Text('Humidity', style: TextStyle(color: Colors.white, fontSize: 16)),
                        Text('${provider.currentHumidity.toStringAsFixed(1)} %', style: const TextStyle(color: Colors.white, fontSize: 36, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}