import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const WeatherApp());
}

class WeatherApp extends StatelessWidget {
  const WeatherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Clima para Niños',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const WeatherHomePage(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class WeatherHomePage extends StatefulWidget {
  const WeatherHomePage({super.key});

  @override
  _WeatherHomePageState createState() => _WeatherHomePageState();
}

class _WeatherHomePageState extends State<WeatherHomePage> {
  final String _apiKey = 'b244482a8c4532095f9c4cc95abb7b85';
  final TextEditingController _cityController = TextEditingController();
  String _temperature = '';
  String _weatherDescription = '';
  String _errorMessage = '';
  List<String> _searchHistory = [];

  @override
  void initState() {
    super.initState();
    _loadSearchHistory();
  }

  Future<void> _loadSearchHistory() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _searchHistory = prefs.getStringList('searchHistory') ?? [];
    });
  }

  Future<void> _saveSearchHistory(String city) async {
    final cleanCity = city.split(',')[0];
    if (_searchHistory.contains(cleanCity)) {
      _searchHistory.remove(cleanCity);
    }
    _searchHistory.insert(0, cleanCity);
    if (_searchHistory.length > 5) {
      _searchHistory = _searchHistory.sublist(0, 5);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('searchHistory', _searchHistory);
    setState(() {});
  }

  Future<void> _getWeather(String city) async {
    if (city.isEmpty) return;
    FocusScope.of(context).unfocus();
    final cleanCity = city.split(',')[0];
    final url =
        'https://api.openweathermap.org/data/2.5/weather?q=$cleanCity&appid=$_apiKey&units=metric&lang=es';
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _temperature = data['main']['temp'].toStringAsFixed(1);
          _weatherDescription = data['weather'][0]['description'];
          _errorMessage = '';
        });
        _saveSearchHistory(cleanCity);
      } else {
        setState(() {
          _errorMessage = 'No se pudo encontrar la ciudad.';
          _temperature = '';
          _weatherDescription = '';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error de conexión. Inténtalo de nuevo.';
        _temperature = '';
        _weatherDescription = '';
      });
    }
  }

  Future<List<String>> _getCitySuggestions(String pattern) async {
    if (pattern.length < 3) {
      return [];
    }
    final url =
        'https://api.openweathermap.org/geo/1.0/direct?q=$pattern&limit=5&appid=$_apiKey';
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final List data = json.decode(response.body);
        final List<String> suggestions = data.map((item) {
          final name = item['name'] ?? '';
          final country = item['country'] ?? '';
          final state = item['state'] ?? '';
          if (state.isNotEmpty) {
            return '$name, $state, $country';
          }
          return '$name, $country';
        }).toList();
        return suggestions.toSet().toList();
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Clima Divertido'),
        backgroundColor: Colors.lightBlue[200],
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TypeAheadField<String>(
                  controller: _cityController,
                  suggestionsCallback: (pattern) async {
                    return await _getCitySuggestions(pattern);
                  },
                  itemBuilder: (context, suggestion) {
                    return ListTile(
                      leading: const Icon(Icons.location_city_outlined),
                      title: Text(suggestion),
                    );
                  },
                  onSelected: (suggestion) {
                    _cityController.text = suggestion;
                    _getWeather(suggestion);
                  },
                  builder: (context, controller, focusNode) {
                    return TextField(
                      controller: controller,
                      focusNode: focusNode,
                      decoration: InputDecoration(
                        labelText: 'Ingresa una ciudad',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        prefixIcon: const Icon(Icons.search),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => _getWeather(_cityController.text),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                  ),
                  child: const Text('Buscar Clima',
                      style: TextStyle(fontSize: 18, color: Colors.black87)),
                ),
                const SizedBox(height: 30),
                if (_errorMessage.isEmpty && _temperature.isNotEmpty)
                  Card(
                    color: Colors.lightBlue[50],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15.0),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        children: [
                          Text(
                            '$_temperature°C',
                            style: const TextStyle(
                                fontSize: 50,
                                fontWeight: FontWeight.bold,
                                color: Colors.blueGrey),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _weatherDescription.toUpperCase(),
                            style: const TextStyle(
                                fontSize: 22, color: Colors.blueGrey),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                if (_errorMessage.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 20.0),
                    child: Text(
                      _errorMessage,
                      style: const TextStyle(color: Colors.red, fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                  ),
                const SizedBox(height: 30),

                // --- SECCIÓN CORREGIDA ---
                if (_searchHistory.isNotEmpty)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Búsquedas Recientes',
                        style: TextStyle(
                            fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      // El SizedBox con altura fija ha sido eliminado.
                      ListView.builder(
                        // Se añaden estas dos propiedades para la corrección:
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _searchHistory.length,
                        itemBuilder: (context, index) {
                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 4.0),
                            child: ListTile(
                              title: Text(_searchHistory[index]),
                              onTap: () {
                                _cityController.text = _searchHistory[index];
                                _getWeather(_searchHistory[index]);
                              },
                            ),
                          );
                        },
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}