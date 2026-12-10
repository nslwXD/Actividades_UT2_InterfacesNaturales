import 'dart:math';

/// detecta una sacudida del movil a partir de las lecturas del acelerometro.
///
/// es dart puro: no usa el sensor ni la hora del sistema, asi se puede
/// probar con pruebas unitarias pasando lecturas e instantes inventados.
class DetectorAgitado {
  DetectorAgitado({
    this.umbral = 15,
    this.pausa = const Duration(seconds: 1),
  });

  /// aceleracion minima (m/s2) que cuenta como sacudida.
  final double umbral;

  /// tiempo tras una sacudida en el que se ignoran las lecturas, para que
  /// un solo gesto (que da varias lecturas altas seguidas) no cuente dos veces.
  final Duration pausa;

  DateTime? _ultimaSacudida;

  /// modulo del vector aceleracion: raiz de x2 + y2 + z2.
  static double modulo(double x, double y, double z) =>
      sqrt(x * x + y * y + z * z);

  /// devuelve true si la lectura es una sacudida nueva.
  ///
  /// el instante llega como parametro en lugar de usar DateTime.now()
  /// para poder probar la pausa sin esperar de verdad.
  bool procesar(double x, double y, double z, DateTime instante) {
    // dentro de la pausa no se mira la lectura
    final ultima = _ultimaSacudida;
    if (ultima != null && instante.difference(ultima) < pausa) return false;

    if (modulo(x, y, z) <= umbral) return false;

    _ultimaSacudida = instante;
    return true;
  }

  /// olvida la ultima sacudida, por ejemplo al volver a activar el gesto.
  void reiniciar() => _ultimaSacudida = null;
}
