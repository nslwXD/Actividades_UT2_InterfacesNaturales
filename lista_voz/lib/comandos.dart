/// ordenes que entiende la app.
enum Comando { anadir, borrar, leer, ayuda, desconocido }

/// palabras clave de cada orden, ya normalizadas (minusculas y sin tildes).
const Map<Comando, Set<String>> _sinonimos = {
  Comando.anadir: {'anadir', 'anade', 'nuevo', 'crear'},
  Comando.borrar: {'borrar', 'borra', 'eliminar', 'quitar'},
  Comando.leer: {'leer', 'lee', 'cuantos', 'lista'},
  Comando.ayuda: {'ayuda', 'comandos'},
};

/// pasa el texto a minusculas y quita tildes, dieresis y la enye.
String normalizar(String texto) {
  const conTilde = 'áéíóúüñ';
  const sinTilde = 'aeiouun';
  final buffer = StringBuffer();
  for (final letra in texto.toLowerCase().split('')) {
    final i = conTilde.indexOf(letra);
    buffer.write(i == -1 ? letra : sinTilde[i]);
  }
  return buffer.toString();
}

/// convierte lo que ha reconocido el microfono en una orden.
///
/// recorre las palabras de la frase en orden y devuelve la primera que sea
/// una palabra clave. asi "por favor anade uno" es [Comando.anadir].
Comando interpretarComando(String texto) {
  // separa por todo lo que no sea letra o numero: espacios, comas, signos...
  final palabras = normalizar(texto)
      .split(RegExp(r'[^a-z0-9]+'))
      .where((p) => p.isNotEmpty);

  for (final palabra in palabras) {
    for (final entrada in _sinonimos.entries) {
      if (entrada.value.contains(palabra)) return entrada.key;
    }
  }
  return Comando.desconocido;
}
