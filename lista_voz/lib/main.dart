import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'comandos.dart';

void main() {
  runApp(const ListaVozApp());
}

class ListaVozApp extends StatelessWidget {
  const ListaVozApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lista por voz',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
      ),
      home: const PantallaLista(),
    );
  }
}

class PantallaLista extends StatefulWidget {
  const PantallaLista({super.key});

  @override
  State<PantallaLista> createState() => _PantallaListaState();
}

class _PantallaListaState extends State<PantallaLista> {
  // reconocimiento (voz a texto) y sintesis (texto a voz)
  final SpeechToText _voz = SpeechToText();
  final FlutterTts _tts = FlutterTts();

  // true si hay permiso de microfono y servicio de reconocimiento
  bool _disponible = false;
  bool _escuchando = false;

  // lo que se va oyendo y la ultima orden entendida
  String _transcripcion = '';
  String _ultimaOrden = '';
  // lo que la app responde, se dice en voz alta y tambien se muestra
  String _respuesta = '';

  final List<String> _elementos = [];

  @override
  void initState() {
    super.initState();
    _iniciarVoz();
  }

  Future<void> _iniciarVoz() async {
    // initialize pide el permiso de microfono; devuelve false si no hay
    // permiso o si el movil no tiene servicio de reconocimiento
    final disponible = await _voz.initialize(
      onStatus: _alCambiarEstado,
      onError: (error) => _alCambiarEstado('notListening'),
    );
    await _tts.setLanguage('es-ES');
    if (!mounted) return;
    setState(() => _disponible = disponible);
  }

  // el reconocedor avisa de si esta escuchando o ha terminado
  void _alCambiarEstado(String estado) {
    if (!mounted) return;
    setState(() => _escuchando = estado == SpeechToText.listeningStatus);
  }

  Future<void> _escuchar() async {
    if (!_disponible || _escuchando) return;
    await _tts.stop(); // que la app no se oiga a si misma
    setState(() => _transcripcion = '');
    await _voz.listen(
      onResult: _alReconocer,
      listenOptions: SpeechListenOptions(
        localeId: 'es_ES',
        listenFor: const Duration(seconds: 5),
      ),
    );
  }

  void _alReconocer(SpeechRecognitionResult resultado) {
    // recognizedWords llega mientras se habla: se muestra en pantalla
    setState(() => _transcripcion = resultado.recognizedWords);
    // la orden solo se ejecuta con el resultado final, si no se repetiria
    if (resultado.finalResult) {
      _ejecutar(interpretarComando(resultado.recognizedWords));
    }
  }

  // la voz y los botones acaban aqui, asi hacen exactamente lo mismo
  Future<void> _ejecutar(Comando comando) async {
    setState(() => _ultimaOrden = comando.name);
    switch (comando) {
      case Comando.anadir:
        final numero = _elementos.length + 1;
        setState(() => _elementos.add('Elemento $numero'));
        await _decir('Añadido el elemento $numero');
      case Comando.borrar:
        if (_elementos.isEmpty) {
          await _decir('La lista está vacía');
          return;
        }
        final numero = _elementos.length;
        setState(() => _elementos.removeLast());
        await _decir('Borrado el elemento $numero');
      case Comando.leer:
        final n = _elementos.length;
        await _decir(n == 1 ? 'Hay 1 elemento' : 'Hay $n elementos');
      case Comando.ayuda:
        await _decir('Puedes decir: añadir, borrar, leer o ayuda');
      case Comando.desconocido:
        // el aviso visible con snackbar se anade en el paso 4
        await _decir('No he entendido la orden');
    }
  }

  Future<void> _decir(String texto) async {
    // la respuesta se ve en pantalla aunque no se oiga
    setState(() => _respuesta = texto);
    await _tts.stop(); // corta la frase anterior si aun se esta leyendo
    // el idioma se fija antes de cada frase: en web las voces cargan tarde
    await _tts.setLanguage('es-ES');
    await _tts.speak(texto);
  }

  @override
  void dispose() {
    _voz.stop();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lista por voz')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(
                  _transcripcion.isEmpty
                      ? 'Pulsa el micrófono y di una orden'
                      : _transcripcion,
                  style: Theme.of(context).textTheme.titleMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text('Última orden: ${_ultimaOrden.isEmpty ? '-' : _ultimaOrden}'),
                if (_respuesta.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.volume_up, size: 20),
                      const SizedBox(width: 6),
                      Flexible(child: Text(_respuesta)),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              itemCount: _elementos.length,
              itemBuilder: (context, i) => ListTile(
                leading: CircleAvatar(child: Text('${i + 1}')),
                title: Text(_elementos[i]),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _disponible ? _escuchar : null,
        tooltip: 'Escuchar una orden',
        child: Icon(_escuchando ? Icons.mic : Icons.mic_none),
      ),
    );
  }
}
