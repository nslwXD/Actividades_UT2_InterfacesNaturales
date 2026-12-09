# Actividades UT2 · Interfaces naturales

Desarrollo de interfaces · 2º DAM · curso 2026/2027

| Actividad | Carpeta | Rama |
|---|---|---|
| 1 · Lista controlada por voz | [`lista_voz`](lista_voz) | `actividad-1` |
| 2 · Agitar para deshacer | `notas_gestos` | `actividad-2` |


## Actividad 1 · Lista controlada por voz

App en Flutter con una lista que se maneja con la voz: se pulsa el micrófono, se dice una orden y la app la ejecuta y responde en voz alta. Todo lo que se hace con la voz se puede hacer también con botones.

Captura de la app en el emulador(capturas/actividad1_lista_voz.png)

#### 1. ¿El reconocimiento funciona en el dispositivo o en la nube?

**Prueba en modo avión** (emulador Android 16 con Google Play): al pulsar el micrófono suena el aviso de escucha, pero se cierra al momento sin reconocer nada. El registro del sistema (`adb logcat`) muestra lo que ocurre:

1. Primero lo intenta el reconocedor **en la nube** (`NetworkSpeechRecognizer`), que falla con `ERR_INTERNET_DISCONNECTED`.
2. Después Android prueba el reconocedor **en el dispositivo** (`SodaSpeechRecognizer`), que también falla porque no está descargado el paquete de idioma español (`LANGUAGE_PACK_ERROR`).
3. La app recibe el error `error_language_unavailable` y avisa al usuario de que use los botones.

**Conclusión:** en mi dispositivo el reconocimiento se hace **en la nube**. Solo funcionaría sin conexión si se descargara el español para el reconocimiento sin conexión en los ajustes de voz de Google.

`speech_to_text` no reconoce la voz por sí mismo: usa el reconocedor del sistema, en Android el de Google. Según el móvil y los idiomas descargados, ese reconocedor trabaja en el propio dispositivo o envía el audio a los servidores de Google. Por eso el resultado puede cambiar de un móvil a otro.

| Criterio | Reconocimiento en el dispositivo | Reconocimiento en la nube |
|---|---|---|
| **Privacidad** | El audio no sale del móvil. | La voz viaja a un servidor de Google. La voz es un dato personal, así que habría que informar al usuario (RGPD). |
| **Coste** | Gratuito. | Gratuito para la app porque lo paga el sistema, pero consume datos móviles. Un servicio en la nube propio se pagaría por minuto de audio. |
| **Latencia** | Respuesta inmediata, sin depender de la red. | Depende de la conexión: con mala cobertura tarda o falla. Sin red no funciona. |
| **Plataforma** | Solo si el móvil tiene el modelo de idioma descargado (Android 12+ o paquetes de voz sin conexión). | Funciona en cualquier móvil con el servicio de Google y conexión. En web siempre es en la nube. |

Para una lista de órdenes cortas, lo ideal es el reconocimiento en el dispositivo: no hace falta la precisión de un modelo grande y se gana en privacidad y en rapidez.

#### 2. Situaciones en las que no se puede usar la voz

1. **Un lugar en silencio** (biblioteca, clase, transporte público): hablarle al móvil molesta o da vergüenza. La app ofrece los botones Añadir, Borrar, Leer y Ayuda, que hacen exactamente lo mismo que las órdenes de voz porque llaman a la misma función.
2. **Mucho ruido o una dificultad para hablar** (calle, taller, una persona con problemas de habla): el reconocedor no entiende la orden. La app enseña lo que ha oído en un SnackBar, explica cómo pedir ayuda y no ejecuta nada por error. Los botones siguen disponibles.

Otros casos que también resuelve: si el usuario **deniega el permiso de micrófono**, o si el reconocedor necesita internet y **no hay conexión**, la app lo explica con un aviso y se maneja solo con botones.
