import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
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
      debugShowCheckedModeBanner: false,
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

  // false mientras se comprueba si hay voz, para no mostrar avisos antes de tiempo
  bool _iniciado = false;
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
    bool disponible;
    try {
      disponible = await _voz.initialize(
        onStatus: _alCambiarEstado,
        onError: _alFallarVoz,
      );
    } catch (_) {
      // plataformas sin reconocimiento lanzan una excepcion
      disponible = false;
    }
    await _tts.setLanguage('es-ES');
    if (!mounted) return;
    setState(() {
      _disponible = disponible;
      _iniciado = true;
    });
  }

  // el reconocedor avisa de si esta escuchando o ha terminado
  void _alCambiarEstado(String estado) {
    if (!mounted) return;
    setState(() => _escuchando = estado == SpeechToText.listeningStatus);
  }

  void _alFallarVoz(SpeechRecognitionError error) {
    if (!mounted) return;
    setState(() => _escuchando = false);
    switch (error.errorMsg) {
      // no se ha dicho nada o no se ha entendido ninguna palabra
      case 'error_no_match':
      case 'error_speech_timeout':
        _avisar('No te he oído. Pulsa el micrófono y habla.');
      // el usuario ha quitado el permiso con la app abierta
      case 'error_permission':
      case 'error_insufficient_permissions':
        setState(() => _disponible = false);
      // el reconocedor necesita internet y no hay conexion (modo avion)
      case 'error_network':
      case 'error_network_timeout':
      case 'error_server':
      case 'error_server_disconnected':
        _avisar('Sin conexión: el reconocimiento de voz necesita internet. '
            'Usa los botones.');
      // sin red android prueba en el dispositivo, pero falta el idioma descargado
      case 'error_language_unavailable':
      case 'error_language_not_supported':
        _avisar('Sin conexión y sin el español descargado para usar la voz '
            'sin internet. Usa los botones.');
      // cualquier otro fallo tambien se explica, nunca se queda en silencio
      default:
        _avisar('No se ha podido usar la voz (${error.errorMsg}). '
            'Usa los botones.');
    }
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

  Future<void> _dejarDeEscuchar() async {
    await _voz.stop();
  }

  void _alReconocer(SpeechRecognitionResult resultado) {
    // recognizedWords llega mientras se habla: se muestra en pantalla
    setState(() => _transcripcion = resultado.recognizedWords);
    // la orden solo se ejecuta con el resultado final, si no se repetiria
    if (resultado.finalResult) {
      final oido = resultado.recognizedWords;
      _ejecutar(interpretarComando(oido), oido: oido);
    }
  }

  // la voz y los botones acaban aqui, asi hacen exactamente lo mismo
  Future<void> _ejecutar(Comando comando, {String oido = ''}) async {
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
        // se ensena lo que se ha oido y como pedir ayuda
        final mensaje = oido.trim().isEmpty
            ? 'No te he oído. Di «ayuda» para oír las órdenes.'
            : 'No he entendido «$oido». Di «ayuda» para oír las órdenes.';
        _avisar(mensaje);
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

  void _avisar(String mensaje) {
    final mensajero = ScaffoldMessenger.of(context);
    mensajero.hideCurrentSnackBar(); // que no se acumulen avisos
    mensajero.showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  void dispose() {
    // liberar el microfono y cortar la voz al salir de la pantalla
    _voz.stop();
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colores = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lista por voz'),
        actions: [
          IconButton(
            onPressed: () => _ejecutar(Comando.ayuda),
            icon: const Icon(Icons.help_outline),
            tooltip: 'Ayuda: oír las órdenes',
          ),
        ],
      ),
      body: Column(
        children: [
          // aviso cuando la voz no se puede usar; la app sigue con botones
          if (_iniciado && !_disponible)
            Container(
              width: double.infinity,
              color: colores.errorContainer,
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(Icons.mic_off, color: colores.onErrorContainer),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'La voz no está disponible: falta el permiso de micrófono '
                      'o el móvil no tiene servicio de reconocimiento. '
                      'Puedes usar los botones de abajo.',
                      style: TextStyle(color: colores.onErrorContainer),
                    ),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Text(
                  _escuchando
                      ? (_transcripcion.isEmpty ? 'Escuchando…' : _transcripcion)
                      : (_transcripcion.isEmpty
                          ? 'Pulsa el micrófono y di una orden'
                          : _transcripcion),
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
            child: _elementos.isEmpty
                ? const Center(child: Text('La lista está vacía'))
                : ListView.builder(
                    itemCount: _elementos.length,
                    itemBuilder: (context, i) => ListTile(
                      leading: CircleAvatar(child: Text('${i + 1}')),
                      title: Text(_elementos[i]),
                    ),
                  ),
          ),
        ],
      ),
      // alternativa tactil: los mismos comandos que la voz
      bottomNavigationBar: SafeArea(
        child: Padding(
          // hueco a la derecha para el boton del microfono
          padding: const EdgeInsets.fromLTRB(12, 8, 88, 8),
          child: Row(
            children: [
              _botonOrden(Icons.add, 'Añadir', 'Añadir un elemento', Comando.anadir),
              const SizedBox(width: 8),
              _botonOrden(Icons.remove, 'Borrar', 'Borrar el último elemento',
                  Comando.borrar),
              const SizedBox(width: 8),
              _botonOrden(Icons.format_list_numbered, 'Leer',
                  'Decir cuántos elementos hay', Comando.leer),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: !_disponible
            ? null
            : (_escuchando ? _dejarDeEscuchar : _escuchar),
        tooltip: !_disponible
            ? 'Micrófono no disponible'
            : (_escuchando ? 'Dejar de escuchar' : 'Escuchar una orden'),
        // rojo mientras escucha, gris si no se puede usar
        backgroundColor: !_disponible
            ? colores.surfaceContainerHighest
            : (_escuchando ? colores.error : colores.primaryContainer),
        foregroundColor: !_disponible
            ? colores.onSurface.withValues(alpha: 0.38)
            : (_escuchando ? colores.onError : colores.onPrimaryContainer),
        child: Icon(
          !_disponible
              ? Icons.mic_off
              : (_escuchando ? Icons.mic : Icons.mic_none),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endContained,
    );
  }

  Widget _botonOrden(IconData icono, String texto, String ayuda, Comando comando) {
    return Expanded(
      child: Tooltip(
        message: ayuda,
        child: FilledButton.tonalIcon(
          onPressed: () => _ejecutar(comando),
          // menos relleno para que el texto quepa en una sola linea
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          icon: Icon(icono, size: 18),
          label: Text(texto, maxLines: 1, softWrap: false),
        ),
      ),
    );
  }
}
