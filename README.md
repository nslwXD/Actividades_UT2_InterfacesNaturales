# Actividades UT2 · Interfaces naturales

Desarrollo de interfaces · 2º DAM · curso 2026/2027

| Actividad | Carpeta | Rama |
|---|---|---|
| 1 · Lista controlada por voz | `lista_voz` | `actividad-1` |
| 2 · Agitar para deshacer | [`notas_gestos`](notas_gestos) | `actividad-2` |


## Actividad 2 · Agitar para deshacer

App de notas en Flutter en la que agitar el móvil recupera la última nota borrada. El gesto es opcional: siempre hay un botón «Deshacer» y se puede desactivar con un interruptor, como exige el criterio 2.5.4 de WCAG 2.2.

Captura de la app en el emulador ![(capturas/actividad2_notas_gestos.png)]

#### 1. Umbrales de 10, 15 y 25 m/s² caminando con el móvil en la mano

| Umbral | Qué ocurre al caminar |
|---|---|
| **10 m/s²** | Demasiado sensible: bajar una escalera o balancear el brazo superan 10 m/s² y recuperan la nota sin querer. |
| **15 m/s²** | Caminar normal no llega a 15 m/s², pero una sacudida intencionada sí lo supera con facilidad. |
| **25 m/s²** | Nunca se dispara por error, pero hay que agitar con mucha fuerza. A algunas personas les costaría hacerlo. |

**Conclusión:** elijo **15 m/s²** porque es el equilibrio entre no activarse por accidente al moverse (el problema de 10) y no obligar a un gesto exagerado (el problema de 25). Además, la pausa de 1 segundo del detector evita que una misma sacudida cuente varias veces.

#### 2. ¿Por qué `userAccelerometerEventStream` y no `accelerometerEventStream`?

`accelerometerEventStream` mide la aceleración **incluida la gravedad**. Con el móvil quieto sobre la mesa no marca 0, sino unos **9,8 m/s²**, y ese valor está ahí siempre: al inclinar el móvil la gravedad solo se reparte entre los ejes, pero el módulo sigue siendo 9,8.

1. Con un umbral bajo, por ejemplo 10, el móvil en reposo ya estaría casi en el límite y cualquier pequeño movimiento lo dispararía.
2. Con 15, en realidad solo detectaríamos los movimientos que añaden más de 5 m/s² sobre la gravedad, así que el umbral no significaría lo que dice.

`userAccelerometerEventStream` resta la gravedad: en reposo mide **cerca de 0** y solo sube cuando el usuario mueve el móvil. Así el umbral mide de verdad la fuerza de la sacudida, sea cual sea la orientación.

#### 3. Las dos condiciones de WCAG 2.5.4 que cumple la app

1. **La función se puede hacer también desde la interfaz, sin movimiento:** recuperar la nota se puede hacer con el botón «Deshacer» del aviso. Una persona que no puede agitar el móvil, o que lo tiene fijo en un soporte, no pierde la función.
2. **La respuesta al movimiento se puede desactivar** para evitar activaciones accidentales: el interruptor «Agitar para deshacer» (y el icono de la barra superior) deja de escuchar el sensor.

Otros casos que también resuelve: si el dispositivo **no tiene acelerómetro**, la app desactiva el interruptor, lo explica con un aviso y se maneja solo con el botón «Deshacer».
