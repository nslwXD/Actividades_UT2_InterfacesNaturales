import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'detector_agitado.dart';

void main() {
  runApp(const NotasGestosApp());
}

class NotasGestosApp extends StatelessWidget {
  const NotasGestosApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Notas',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      home: const PantallaNotas(),
      debugShowCheckedModeBanner: false,
    );
  }
}

/// una nota con un id unico, para que dismissible no confunda dos notas
/// que tengan el mismo texto.
class Nota {
  Nota(this.id, this.texto);
  final int id;
  final String texto;
}

class PantallaNotas extends StatefulWidget {
  const PantallaNotas({super.key});

  @override
  State<PantallaNotas> createState() => _PantallaNotasState();
}

class _PantallaNotasState extends State<PantallaNotas> {
  final List<Nota> _notas = [];
  final TextEditingController _campo = TextEditingController();
  int _siguienteId = 0;

  // la ultima nota borrada y su posicion, para poder deshacer
  ({Nota nota, int posicion})? _ultimaBorrada;

  // gesto de agitar
  final DetectorAgitado _detector = DetectorAgitado();
  StreamSubscription<UserAccelerometerEvent>? _suscripcion;
  bool _agitarActivo = true;
  bool _hayAcelerometro = true;

  // avisa cuando la app pasa a segundo plano y cuando vuelve
  late final AppLifecycleListener _ciclo;

  @override
  void initState() {
    super.initState();
    _escucharSensor();
    // en segundo plano no se escucha el sensor, para no gastar bateria
    _ciclo = AppLifecycleListener(
      onHide: _dejarDeEscuchar,
      onShow: () {
        if (_agitarActivo) _escucharSensor();
      },
    );
  }

  // ---------- sensor ----------

  void _escucharSensor() {
    if (_suscripcion != null || !_hayAcelerometro) return;
    _detector.reiniciar();
    try {
      // aceleracion sin la gravedad: en reposo mide cerca de 0
      _suscripcion = userAccelerometerEventStream(
        samplingPeriod: SensorInterval.gameInterval, // unas 50 lecturas por segundo
      ).listen(
        _alLeer,
        onError: (_) => _sinSensor(),
        cancelOnError: true,
      );
    } catch (_) {
      // en plataformas sin el plugin (escritorio) falla al suscribirse
      _sinSensor();
    }
  }

  void _dejarDeEscuchar() {
    _suscripcion?.cancel(); // sin esto el sensor sigue gastando bateria
    _suscripcion = null;
  }

  void _alLeer(UserAccelerometerEvent e) {
    if (_detector.procesar(e.x, e.y, e.z, e.timestamp)) {
      // si no hay nada que deshacer, la sacudida no hace nada
      if (_ultimaBorrada != null) _recuperar(porGesto: true);
    }
  }

  void _sinSensor() {
    _dejarDeEscuchar();
    if (!mounted) return;
    setState(() {
      _hayAcelerometro = false;
      _agitarActivo = false;
    });
    _avisar('Este dispositivo no tiene acelerómetro');
  }

  void _cambiarAgitar(bool activo) {
    setState(() => _agitarActivo = activo);
    activo ? _escucharSensor() : _dejarDeEscuchar();
  }

  // ---------- notas ----------

  void _anadir() {
    final texto = _campo.text.trim();
    if (texto.isEmpty) return;
    setState(() => _notas.add(Nota(_siguienteId++, texto)));
    _campo.clear();
  }

  void _borrar(int posicion) {
    final nota = _notas[posicion];
    setState(() {
      _notas.removeAt(posicion);
      _ultimaBorrada = (nota: nota, posicion: posicion);
    });
    final mensajero = ScaffoldMessenger.of(context);
    mensajero.hideCurrentSnackBar();
    mensajero.showSnackBar(
      SnackBar(
        content: Text(_agitarActivo
            ? 'Nota borrada. Agita el móvil o pulsa Deshacer'
            : 'Nota borrada'),
        // alternativa tactil al gesto
        action: SnackBarAction(label: 'Deshacer', onPressed: _recuperar),
      ),
    );
  }

  void _recuperar({bool porGesto = false}) {
    final borrada = _ultimaBorrada;
    if (borrada == null) return;
    setState(() {
      // si la lista ha encogido, se coloca al final
      final posicion = borrada.posicion.clamp(0, _notas.length);
      _notas.insert(posicion, borrada.nota);
      _ultimaBorrada = null;
    });
    if (porGesto) {
      _avisar('Nota recuperada al agitar');
    } else {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
    }
  }

  void _avisar(String mensaje) {
    final mensajero = ScaffoldMessenger.of(context);
    mensajero.hideCurrentSnackBar();
    mensajero.showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  void dispose() {
    _dejarDeEscuchar();
    _ciclo.dispose();
    _campo.dispose();
    super.dispose();
  }

  // ---------- interfaz ----------

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notas'),
        actions: [
          // indica si el gesto esta activo; pulsarlo tambien lo cambia
          IconButton(
            onPressed: _hayAcelerometro ? () => _cambiarAgitar(!_agitarActivo) : null,
            icon: Icon(_agitarActivo ? Icons.vibration : Icons.mobile_off),
            color: _agitarActivo ? colores.primary : null,
            tooltip: _agitarActivo
                ? 'Agitar para deshacer: activado. Agita el móvil para recuperar la última nota borrada'
                : 'Agitar para deshacer: desactivado',
          ),
        ],
      ),
      body: Column(
        children: [
          SwitchListTile(
            title: const Text('Agitar para deshacer'),
            subtitle: Text(
              _hayAcelerometro
                  ? 'Agita el móvil para recuperar la última nota borrada'
                  : 'Este dispositivo no tiene acelerómetro',
            ),
            secondary: const Icon(Icons.vibration),
            value: _agitarActivo,
            // sin sensor el interruptor queda deshabilitado
            onChanged: _hayAcelerometro ? _cambiarAgitar : null,
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _campo,
                    decoration: const InputDecoration(
                      labelText: 'Nueva nota',
                      border: OutlineInputBorder(),
                    ),
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _anadir(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _anadir,
                  icon: const Icon(Icons.add),
                  tooltip: 'Añadir nota',
                ),
              ],
            ),
          ),
          Expanded(
            child: _notas.isEmpty
                ? const Center(child: Text('No hay notas'))
                : ListView.builder(
                    itemCount: _notas.length,
                    itemBuilder: (context, i) {
                      final nota = _notas[i];
                      return Dismissible(
                        key: ValueKey(nota.id),
                        onDismissed: (_) => _borrar(i),
                        background: Container(
                          color: colores.errorContainer,
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Icon(Icons.delete, color: colores.onErrorContainer),
                        ),
                        secondaryBackground: Container(
                          color: colores.errorContainer,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Icon(Icons.delete, color: colores.onErrorContainer),
                        ),
                        child: ListTile(
                          leading: const Icon(Icons.sticky_note_2_outlined),
                          title: Text(nota.texto),
                          trailing: IconButton(
                            onPressed: () => _borrar(i),
                            icon: const Icon(Icons.delete_outline),
                            tooltip: 'Borrar nota',
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
