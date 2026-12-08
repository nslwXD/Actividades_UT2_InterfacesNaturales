import 'package:flutter_test/flutter_test.dart';
import 'package:lista_voz/comandos.dart';

void main() {
  group('interpretarComando', () {
    test('no distingue mayúsculas ni tildes', () {
      expect(interpretarComando('Añade'), Comando.anadir);
      expect(interpretarComando('anade'), Comando.anadir);
      expect(interpretarComando('AÑADIR'), Comando.anadir);
    });

    test('acepta sinónimos de añadir', () {
      expect(interpretarComando('nuevo'), Comando.anadir);
      expect(interpretarComando('crear'), Comando.anadir);
    });

    test('acepta sinónimos de borrar', () {
      expect(interpretarComando('borra'), Comando.borrar);
      expect(interpretarComando('Eliminar'), Comando.borrar);
      expect(interpretarComando('quitar'), Comando.borrar);
    });

    test('acepta sinónimos de leer', () {
      expect(interpretarComando('lee'), Comando.leer);
      expect(interpretarComando('¿Cuántos hay?'), Comando.leer);
      expect(interpretarComando('lista'), Comando.leer);
    });

    test('acepta sinónimos de ayuda', () {
      expect(interpretarComando('ayuda'), Comando.ayuda);
      expect(interpretarComando('¿Qué comandos hay?'), Comando.ayuda);
    });

    test('reconoce la orden dentro de una frase', () {
      expect(interpretarComando('por favor añade uno'), Comando.anadir);
      expect(interpretarComando('quiero borrar el último'), Comando.borrar);
    });

    test('texto vacío es desconocido', () {
      expect(interpretarComando(''), Comando.desconocido);
      expect(interpretarComando('   '), Comando.desconocido);
    });

    test('cualquier otra cosa es desconocido', () {
      expect(interpretarComando('hola'), Comando.desconocido);
      expect(interpretarComando('qué tiempo hace'), Comando.desconocido);
    });

    test('no confunde palabras que solo contienen la clave', () {
      // "leere" (con tilde) contiene "lee", pero no es la misma palabra.
      expect(interpretarComando('leeré'), Comando.desconocido);
    });
  });
}
