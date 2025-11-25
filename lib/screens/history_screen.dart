// lib/screens/history_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../providers/database_provider.dart';
import '../models/sensor_data.dart';
import '../main.dart'; // Akses ke warna kustom (primaryBlue, secondaryGreen, shadowColor)

class HistoryScreen extends StatelessWidget {
  
  // Fungsi untuk konversi data historis menjadi FlSpot
  List<FlSpot> _getSpots(List<SensorData> data, String type) {
    List<FlSpot> spots = [];
    // Batasi data untuk visualisasi (misalnya, 50 titik data terbaru)
    int limit = data.length > 50 ? 50 : data.length; 
    
    for (int i = 0; i < limit; i++) {
      double yValue = (type == 'temp') ? data[i].temperature : data[i].humidity;
      // Gunakan indeks sebagai nilai X (waktu relatif dari 0 hingga 49)
      spots.add(FlSpot(i.toDouble(), yValue));
    }
    // Balik urutan spots agar data terbaru muncul di sisi kanan grafik
    return spots.reversed.toList(); 
  }

  // Widget untuk membuat Line Chart kustom
  Widget _buildLineChart(
    List<FlSpot> spots, 
    String title, 
    Color color, 
    String unit,
    double minY,
    double maxY,
  ) {
    if (spots.isEmpty) {
      return const Center(child: Text("No data to display chart."));
    }
    
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(top: 20, bottom: 20),
      height: 300,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: const [
          BoxShadow(
            color: shadowColor, 
            blurRadius: 10,
            offset: Offset(0, 5)
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
          const SizedBox(height: 10),
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: const FlGridData(show: true, drawVerticalLine: false),
                
                titlesData: FlTitlesData(
                  // Menonaktifkan Sumbu Kanan (RIGHT) dan Atas (TOP)
                  rightTitles: const AxisTitles(sideTitles: SideTitles()),
                  topTitles: const AxisTitles(sideTitles: SideTitles()),
                  
                  // Bottom Titles (Label X)
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      reservedSize: 30,
                      interval: 10,
                      getTitlesWidget: (value, meta) => SideTitleWidget(
                        axisSide: meta.axisSide,
                        space: 8.0,
                        child: Text('${value.toInt()}', style: const TextStyle(color: Colors.grey, fontSize: 10)),
                      ),
                    ),
                  ),

                  // Left Titles (Label Y)
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      reservedSize: 40,
                      getTitlesWidget: (value, meta) => Text('${value.toInt()} $unit', style: const TextStyle(color: Colors.grey, fontSize: 10)),
                      interval: (maxY - minY) / 4, 
                    ),
                  ),
                ),

                borderData: FlBorderData(show: true, border: Border.all(color: Colors.grey.shade300, width: 1)),
                minX: 0,
                maxX: spots.length > 0 ? spots.length.toDouble() - 1 : 0,
                minY: minY,
                maxY: maxY,
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    barWidth: 4,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [color.withOpacity(0.5), color.withOpacity(0.0)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                    color: color,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Widget Saran Berbasis Aturan (Sederhana)
  Widget _buildSuggestionCard(double temp, double hum) {
    String suggestionText;
    Color suggestionColor;

    if (temp > 32.0 || hum > 75.0) {
      suggestionText = "Warning: High temp/humidity. Check ventilation.";
      suggestionColor = Colors.redAccent;
    } else if (temp < 18.0) {
       suggestionText = "Cold: Consider checking the heating system.";
       suggestionColor = primaryBlue;
    } else {
      suggestionText = "System operating within optimal parameters.";
      suggestionColor = secondaryGreen;
    }

    // Helper untuk mengubah warna sedikit lebih gelap
    Color darken(Color color, [double amount = .1]) {
      final hsl = HSLColor.fromColor(color);
      final hslDark = hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0));
      return hslDark.toColor();
    }

    return Card(
      color: suggestionColor.withOpacity(0.1),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: suggestionColor, width: 1.5)
      ),
      child: ListTile(
        leading: Icon(Icons.lightbulb, color: suggestionColor),
        title: Text(suggestionText, style: TextStyle(fontWeight: FontWeight.bold, color: darken(suggestionColor, 0.3))),
        subtitle: Text('Last recorded T: ${temp.toStringAsFixed(1)}°C, H: ${hum.toStringAsFixed(1)}%', style: const TextStyle(fontSize: 12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<DatabaseProvider>(
      builder: (context, provider, child) {
        return FutureBuilder<List<SensorData>>(
          future: provider.getHistoricalData(),
          builder: (context, snapshot) {
            // 1. Handling Loading dan Error
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Center(child: Text('No historical data available.'));
            }

            final dataList = snapshot.data!;
            final latestData = dataList.first;

            // 2. Konversi data untuk Chart
            final tempSpots = _getSpots(dataList, 'temp');
            final humSpots = _getSpots(dataList, 'hum');

            // 3. Tampilan Utama
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // CARD SARAN
                  _buildSuggestionCard(
                    latestData.temperature, 
                    latestData.humidity
                  ),
                  
                  // GRAFIK SUHU (Biru Muda)
                  _buildLineChart(
                    tempSpots, 
                    "Temperature Trend (°C)", 
                    primaryBlue, 
                    "°C",
                    10.0, // Batas bawah suhu
                    40.0, // Batas atas suhu
                  ),
                  
                  // GRAFIK KELEMBABAN (Hijau Muda)
                  _buildLineChart(
                    humSpots, 
                    "Humidity Trend (%)", 
                    secondaryGreen, 
                    "%",
                    0.0, 
                    100.0, 
                  ),
                  
                  const SizedBox(height: 10),
                  Text('Recent Raw Data (${dataList.length})', style: Theme.of(context).textTheme.titleMedium),
                  
                  // Menampilkan 5 entri data mentah terbaru
                  ...dataList.take(5).map((data) => Card(
                    child: ListTile(
                       title: Text('${data.temperature.toStringAsFixed(1)}°C / ${data.humidity.toStringAsFixed(1)}%'),
                       subtitle: Text('Time: ${DateFormat('dd MMM, HH:mm:ss').format(DateTime.fromMillisecondsSinceEpoch(data.timestamp * 1000))}'),
                    ),
                  )).toList(),
                ],
              ),
            );
          },
        );
      },
    );
  }
}