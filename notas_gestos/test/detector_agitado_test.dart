import 'package:flutter_test/flutter_test.dart';
import 'package:notas_gestos/detector_agitado.dart';

void main() {
  // instante fijo de partida: las pruebas no dependen de la hora real
  final t0 = DateTime(2026, 1, 1, 12);

  group('DetectorAgitado', () {
    test('en reposo no detecta nada', () {
      final detector = DetectorAgitado();
      expect(detector.procesar(0, 0, 0, t0), isFalse);
      expect(detector.procesar(0.3, -0.2, 0.5, t0), isFalse);
    });

    test('detecta una sacudida por encima del umbral', () {
      final detector = DetectorAgitado();
      expect(detector.procesar(12, 10, 5, t0), isTrue); // modulo 16,4
    });

    test('ignora una segunda sacudida dentro de la pausa', () {
      final detector = DetectorAgitado();
      expect(detector.procesar(20, 0, 0, t0), isTrue);
      final dentro = t0.add(const Duration(milliseconds: 500));
      expect(detector.procesar(20, 0, 0, dentro), isFalse);
    });

    test('detecta otra sacudida pasada la pausa', () {
      final detector = DetectorAgitado();
      expect(detector.procesar(20, 0, 0, t0), isTrue);
      final despues = t0.add(const Duration(milliseconds: 1100));
      expect(detector.procesar(20, 0, 0, despues), isTrue);
    });

    test('el umbral exacto no es una sacudida, solo si lo supera', () {
      final detector = DetectorAgitado();
      expect(detector.procesar(15, 0, 0, t0), isFalse);
      expect(detector.procesar(15.1, 0, 0, t0), isTrue);
    });

    test('respeta un umbral y una pausa personalizados', () {
      final detector = DetectorAgitado(
        umbral: 25,
        pausa: const Duration(seconds: 2),
      );
      expect(detector.procesar(20, 0, 0, t0), isFalse); // 20 no supera 25
      expect(detector.procesar(30, 0, 0, t0), isTrue);
      final t1 = t0.add(const Duration(milliseconds: 1500));
      expect(detector.procesar(30, 0, 0, t1), isFalse); // aun en la pausa
    });

    test('reiniciar olvida la pausa', () {
      final detector = DetectorAgitado();
      expect(detector.procesar(20, 0, 0, t0), isTrue);
      detector.reiniciar();
      expect(detector.procesar(20, 0, 0, t0), isTrue);
    });

    test('modulo calcula la raiz de x2 + y2 + z2', () {
      expect(DetectorAgitado.modulo(3, 4, 0), 5);
      expect(DetectorAgitado.modulo(0, 0, 0), 0);
    });
  });
}
