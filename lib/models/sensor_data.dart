// lib/models/sensor_data.dart
class SensorData {
  final int? id;
  final int timestamp;
  final double temperature;
  final double humidity;

  SensorData({this.id, required this.timestamp, required this.temperature, required this.humidity});

  Map<String, dynamic> toMap() { 
    return {'timestamp': timestamp, 'temperature': temperature, 'humidity': humidity}; 
  }
  factory SensorData.fromMap(Map<String, dynamic> map) { 
    return SensorData(
      id: map['id'], 
      timestamp: map['timestamp'], 
      temperature: map['temperature'] is int ? map['temperature'].toDouble() : map['temperature'], 
      humidity: map['humidity'] is int ? map['humidity'].toDouble() : map['humidity'],
    ); 
  }
}