import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const DriverApp());

class Shift {
  final DateTime date;
  final int duration;
  final double km;
  final double fuel;
  final double gross;

  Shift({
    required this.date,
    required this.duration,
    required this.km,
    required this.fuel,
    required this.gross,
  });

  double get net => gross - fuel;
}

class DriverApp extends StatelessWidget {
  const DriverApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Paulo Luna',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF121212),
        colorScheme: const ColorScheme.dark(primary: Colors.greenAccent),
      ),
      home: const DriverHomePage(),
    );
  }
}

class DriverHomePage extends StatefulWidget {
  const DriverHomePage({super.key});

  @override
  State<DriverHomePage> createState() => _DriverHomePageState();
}

class _DriverHomePageState extends State<DriverHomePage> with SingleTickerProviderStateMixin {
  late TabController _tabs;
  Timer? _timer;
  int _seconds = 0;
  bool _running = false;
  final List<Shift> _shifts = [];
  String _filter = 'Hoje';

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
  }

  void _start() {
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      setState(() => _seconds++);
    });
    setState(() => _running = true);
  }

  void _pause() {
    _timer?.cancel();
    setState(() => _running = false);
  }

  void _stop() {
    _pause();
    final kmCtrl = TextEditingController();
    final fuelCtrl = TextEditingController();
    final grossCtrl = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Finalizar Jornada'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Tempo trabalhado: ${_formatTime(_seconds)}', 
                style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              TextField(
                controller: kmCtrl, 
                keyboardType: TextInputType.number, 
                decoration: const InputDecoration(labelText: 'KM Rodados', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: fuelCtrl, 
                keyboardType: TextInputType.number, 
                decoration: const InputDecoration(labelText: 'Gasto Combustível (R\$)', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: grossCtrl, 
                keyboardType: TextInputType.number, 
                decoration: const InputDecoration(labelText: 'Faturamento Bruto (R\$)', border: OutlineInputBorder()),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () { Navigator.pop(ctx); _start(); }, child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () {
              final k = double.tryParse(kmCtrl.text.replaceAll(',', '.')) ?? 0.0;
              final f = double.tryParse(fuelCtrl.text.replaceAll(',', '.')) ?? 0.0;
              final g = double.tryParse(grossCtrl.text.replaceAll(',', '.')) ?? 0.0;

              setState(() {
                _shifts.insert(0, Shift(date: DateTime.now(), duration: _seconds, km: k, fuel: f, gross: g));
                _seconds = 0;
              });

              Navigator.pop(ctx);
              _tabs.animateTo(1);
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }

  String _formatTime(int s) {
    final h = (s ~/ 3600).toString().padLeft(2, '0');
    final m = ((s % 3600) ~/ 60).toString().padLeft(2, '0');
    final sec = (s % 60).toString().padLeft(2, '0');
    return '$h:$m:$sec';
  }

  List<Shift> get _filtered {
    final now = DateTime.now();
    return _shifts.where((s) {
      if (_filter == 'Hoje') {
        return s.date.day == now.day && s.date.month == now.month && s.date.year == now.year;
      } else if (_filter == 'Semana') {
        return now.difference(s.date).inDays <= 7;
      } else {
        return s.date.month == now.month && s.date.year == now.year;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    final totalKm = list.fold(0.0, (sum, i) => sum + i.km);
    final totalFuel = list.fold(0.0, (sum, i) => sum + i.fuel);
    final totalNet = list.fold(0.0, (sum, i) => sum + i.net);
    final totalSec = list.fold(0, (sum, i) => sum + i.duration);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Paulo Luna'),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabs,
          tabs: const [
            Tab(icon: Icon(Icons.timer), text: 'Jornada'),
            Tab(icon: Icon(Icons.analytics), text: 'Histórico'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          // ABA CRONÔMETRO
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('TEMPO DE TRABALHO', style: TextStyle(color: Colors.grey, letterSpacing: 2)),
                const SizedBox(height: 15),
                Text(_formatTime(_seconds), style: const TextStyle(fontSize: 54, fontWeight: FontWeight.bold)),
                const SizedBox(height: 35),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (!_running)
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12)),
                        onPressed: _start,
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('INICIAR'),
                      )
                    else
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.amber[800], padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12)),
                        onPressed: _pause,
                        icon: const Icon(Icons.pause),
                        label: const Text('PAUSAR'),
                      ),
                    const SizedBox(width: 15),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red[800], padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12)),
                      onPressed: _seconds > 0 ? _stop : null,
                      icon: const Icon(Icons.stop),
                      label: const Text('TERMINAR'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // ABA HISTÓRICO
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'Hoje', label: Text('Hoje')),
                    ButtonSegment(value: 'Semana', label: Text('Semana')),
                    ButtonSegment(value: 'Mês', label: Text('Mês')),
                  ],
                  selected: {_filter},
                  onSelectionChanged: (set) => setState(() => _filter = set.first),
                ),
              ),
              Card(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                child: Padding(
                  padding: const EdgeInsets.all(14.0),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Horas: ${_formatTime(totalSec)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text('KM: ${totalKm.toStringAsFixed(1)} km', style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const Divider(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Gasolina: R\$ ${totalFuel.toStringAsFixed(2)}', style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                          Text('LÍQUIDO: R\$ ${totalNet.toStringAsFixed(2)}', style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 16)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: list.isEmpty
                    ? const Center(child: Text('Nenhum turno registrado.', style: TextStyle(color: Colors.grey)))
                    : ListView.builder(
                        itemCount: list.length,
                        itemBuilder: (ctx, i) {
                          final item = list[i];
                          return ListTile(
                            leading: const Icon(Icons.drive_eta, color: Colors.greenAccent),
                            title: Text('${item.date.day.toString().padLeft(2,'0')}/${item.date.month.toString().padLeft(2,'0')} - ${_formatTime(item.duration)}'),
                            subtitle: Text('${item.km} km | Gas: R\$ ${item.fuel.toStringAsFixed(2)}'),
                            trailing: Text('R\$ ${item.net.toStringAsFixed(2)}', style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold)),
                          );
                        },
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
