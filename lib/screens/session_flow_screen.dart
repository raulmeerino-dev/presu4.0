import 'package:flutter/material.dart';

import '../database/database_helper.dart';
import '../models/doctor.dart';

class SessionSelection {
  final Doctor doctor;
  final int? patientId;
  final String? patientName;

  const SessionSelection({
    required this.doctor,
    this.patientId,
    this.patientName,
  });
}

class SessionFlowScreen extends StatefulWidget {
  final Widget Function(SessionSelection selection) onSessionReady;

  const SessionFlowScreen({super.key, required this.onSessionReady});

  @override
  State<SessionFlowScreen> createState() => _SessionFlowScreenState();
}

class _SessionFlowScreenState extends State<SessionFlowScreen> {
  final _db = DatabaseHelper.instance;
  final _newDoctorController = TextEditingController();

  List<Doctor> _doctors = [];

  int? _selectedDoctorId;
  bool _loading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadDoctors();
  }

  @override
  void dispose() {
    _newDoctorController.dispose();
    super.dispose();
  }

  Future<void> _loadDoctors() async {
    try {
      setState(() {
        _loading = true;
        _loadError = null;
      });
      await _db.ensureDefaults();
      final doctors = await _db.getDoctors();
      setState(() {
        _doctors = doctors;
        _selectedDoctorId ??= doctors.isNotEmpty ? doctors.first.id : null;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _loadError = e.toString();
      });
    }
  }

  Future<void> _createDoctor() async {
    final name = _newDoctorController.text.trim();
    if (name.isEmpty) return;
    final id = await _db.insertDoctor(Doctor(name: name));
    _newDoctorController.clear();

    final doctors = await _db.getDoctors();
    setState(() {
      _doctors = doctors;
      _selectedDoctorId = id;
    });
  }

  void _continue() {
    final doctor = _doctors.where((d) => d.id == _selectedDoctorId).firstOrNull;
    if (doctor == null) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => widget.onSessionReady(
          SessionSelection(doctor: doctor),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Inicio de sesión clínica')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 34),
                        const SizedBox(height: 8),
                        const Text('No se pudo cargar la sesión clínica.'),
                        const SizedBox(height: 6),
                        Text(_loadError!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: _loadDoctors,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Reintentar'),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('1) Doctor', style: TextStyle(fontWeight: FontWeight.bold)),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<int>(
                              initialValue: _selectedDoctorId,
                              items: _doctors
                                  .map((d) => DropdownMenuItem<int>(value: d.id, child: Text(d.name)))
                                  .toList(),
                              onChanged: (value) => setState(() => _selectedDoctorId = value),
                              decoration: const InputDecoration(
                                labelText: 'Seleccionar doctor',
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _newDoctorController,
                                    decoration: const InputDecoration(
                                      labelText: 'Nuevo doctor',
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                FilledButton(onPressed: _createDoctor, child: const Text('Crear')),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Paciente opcional', style: TextStyle(fontWeight: FontWeight.bold)),
                            SizedBox(height: 8),
                            Text(
                              'Puedes entrar solo con doctor para revisar. '
                              'El paciente se selecciona al crear o editar un presupuesto.',
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _selectedDoctorId != null ? _continue : null,
                      icon: const Icon(Icons.arrow_forward),
                      label: const Text('Entrar a pantalla principal'),
                    ),
                  ],
                ),
    );
  }
}

extension<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}
