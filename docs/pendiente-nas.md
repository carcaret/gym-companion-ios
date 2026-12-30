# Pendiente para terminar en el NAS

Lo que queda por comprobar desde el NAS o con el iPhone en la mano: la app solo se compila y se
prueba en el CI. Al comprobarlo, se borra la línea; cuando no quede nada, el fichero.

## Comprobaciones que solo se pueden hacer desde el NAS

- [ ] Los datos de la app se conservan tras la reinstalación (pendiente desde #6: comprobar con
      `house_arrest` antes y después de una instalación que `Application Support/GymCompanion/`
      sigue ahí).

## Por sub-issue

### #7 Sincronización con GitHub

Hecho y probado en Docker (con la ida y vuelta del `db.json` real idéntica) y en el CI.
Falta lo que necesita el iPhone o el NAS:

- [ ] El Llavero en el iPhone firmado con la cuenta gratuita: guardar el token desde los ajustes (#14)
      y comprobar que sigue tras cerrar la app y tras una reinstalación de ios-signer. Si
      `SecItemAdd` falla en el iPhone (`KeychainError`), mirar si plumesign pone
      `keychain-access-groups` en los entitlements; la salida sería firmar ad hoc con un
      `.entitlements` como en #3.
- [ ] Sincronización real: configurada contra `carcaret/gym-data` el 2026-11-01 (al guardar, la app
      subió un `db.json` idéntico byte a byte al de la PWA). Falta comprobar que un cambio en la app
      crea un commit "Gym Companion update AAAA-MM-DD" y que el diff solo muestra lo cambiado.
- [ ] Que la PWA lee bien el `db.json` que escribe la app (abrirla tras una subida de la app).
- [ ] Segundo plano: hacer un cambio fuera de un entreno y bloquear el iPhone en menos de 500 ms;
      el commit debe llegar igual (tarea en segundo plano de `UIKitBackgroundActivity`).

### #8 Navegación

- [ ] Ver en el iPhone las tres pestañas (Entrenar, Historial, Progreso) con el
      indicador de sincronización arriba a la derecha; en sus ajustes (menú del indicador), la
      versión y la compilación.

### #9 Entrenar

- [ ] Entrenar de verdad con la app un día en el gimnasio: elegir rutina, ajustar pesos y reps con
      una mano, cambiar un ejercicio, terminar. Mirar sobre todo:
  - que los campos de peso, series y objetivo aceptan lo tecleado al tocar fuera;
  - que arrastrar para reordenar funciona en la lista (mantener pulsada la tarjeta);
  - que, sin red al terminar, la nube se queda en amarillo y sube sola al volver la red.
- [ ] Deslizar una tarjeta del entreno a la derecha enseña "Cambiar por otro" y "Saltar" sin hacer
      nada aunque se deslice del todo; a la izquierda, quitarla pide confirmación.
- [ ] Ver que la PWA lee bien el entreno que sube la app (lo mismo que en #7, ahora con datos de un
      entreno de verdad).

### #10 Historial

- [ ] En el iPhone: abrir una sesión pasada, «Editar», corregir un peso, la ✓ y comprobar que el
      cambio sube a GitHub (un commit nuevo en `db.json`). La ✕ con cambios pregunta antes de
      tirarlos y no cambia nada.
- [ ] Deslizar una sesión a la izquierda para borrarla pide confirmación.

### Ordenar el entreno (2026-12-25)

- [ ] En el iPhone: mantener pulsada una tarjeta abierta y moverla. Ver si el tiempo hasta que se
      levanta (0,4 s, `HoldAndDragGesture`) y la vibración van bien, y si una llamada a mitad lo
      deja como estaba.

### #138 La ficha del ejercicio

- [ ] En el iPhone: abrir la ficha de un ejercicio con mucha historia. La gráfica se lee sin
      desplazarla, tocar un punto enseña su sesión, cambiar de medida lo conserva y tocar una de las
      últimas sesiones la abre encima.
- [ ] En el iPhone: desde un «+1 rep» de Entrenar, la ficha se abre en «Últimas» y se entiende por
      qué falta; el punto del objetivo se distingue en las barras y tocar otra cambia lo de arriba.
- [ ] En el iPhone: arrastrar por la gráfica y por las barras las recorre sin volver atrás, y la pantalla
      se sigue desplazando al empezar el gesto encima de ellas.
- [ ] Entrenando con el reloj y el iPhone bloqueado: la pantalla de bloqueo enseña el ejercicio del reloj
      y cambia al pasar a otro deslizando. En el reloj, el aro del descanso se corta sin tocar el pulso ni la hora.

### #156 Cambiar las reps en el reloj

- [ ] Con el reloj en la mano: se acierta en las casillas, la corona suma hacia arriba y el dial va con el
      dedo; lo guardado sale en el iPhone, también con él bloqueado, y no vuelve atrás en el reloj.

### La corona, bloqueada durante la serie

- [ ] Con el reloj en la mano: girar la corona no cambia de ejercicio ni de página; deslizar arriba o abajo lo
      cambia a la primera, sin abrir la lista; a los lados sigue pasando de página; descansando, la corona mira otro.

### #12 Progreso

- [ ] Con los datos reales: la sección de ejercicios dice cuántos hay estancados y la de grupos
      pinta las barras con la franja de referencia. Tocar un ejercicio abre su ficha y se vuelve con
      la flecha.

### #13 Catálogo

- [ ] Renombrar un ejercicio y comprobar que el nombre nuevo sale en Entrenar y que llega a
      `db.json` (y que la PWA lo enseña también).

### #14 Ajustes

- [ ] La ✓ con un token malo da "GitHub no acepta el token de acceso. Revisa el token, el repositorio y la rama."
- [ ] Teclado (PR #32): escribir en un campo y tocar fuera lo cierra y vuelve la barra de
      pestañas; también desplazar la pantalla. Probarlo además en las
      reps del entreno, el buscador de Todos los ejercicios y el editor del Catálogo.

### #15 Paridad y paso definitivo

Hecho fuera del NAS: la tabla global (`docs/paridad.md`, 829 de 829 tests de la PWA portados o
justificados) y `CLAUDE.md` al día. Falta, y es del usuario:

- [ ] Entrenar una semana solo con la app nativa y decir si se echa algo en falta.
- [ ] Decidir el futuro de la PWA (archivarla, dejarla de solo lectura…) y, si se retira, si
      cambia el formato de `db.json`. Los datos ya están en el repo privado `carcaret/gym-data`
      (2026-11-01). Ojo: guardar en la PWA la configuración de `gym-data` sube lo que tenga la PWA
      encima, sin bajar antes lo de GitHub.
- [ ] Cerrar #15 y la épica #1 cuando lo anterior esté hecho.

### #104 Salud en `salud.json`

Hecho y probado en Docker (las reglas, el formato y la subida, en el paquete). Falta lo que necesita
el iPhone:

- [ ] Al abrir la app con esta versión sale la hoja de permisos de Salud (peso, % de grasa, masa
      sin grasa, cintura y nutrición) y, tras aceptarla, aparece `salud.json` en `gym-data`, junto
      al `db.json`, con un commit "Salud update AAAA-MM-DD".
- [ ] En los ajustes de sincronización, la sección «Salud» dice cuántos pesajes, medidas de
      cintura y días de comida hay, y «subido» o «al día».
- [ ] En el `salud.json`: los pesajes de Fitdays llevan peso, % de grasa y masa sin grasa juntos (si
      salieran por separado, la báscula no los escribe en el mismo segundo y habría que juntarlos
      con margen), y los pesos viejos de MacroFactor van con `fecha`, sin hora.

### #114 Estatura, perfil, actividad, sueño, FC en reposo y VFC en `salud.json`

Hecho y probado en Docker (las reglas y el formato, en el paquete). Falta lo que necesita el iPhone:

- [ ] Al abrir la app con esta versión, la hoja de permisos de Salud pregunta solo por lo nuevo
      (estatura, pasos, energía activa, sueño, FC en reposo, VFC, sexo y fecha de nacimiento).
- [ ] En el `salud.json`: `perfil` con `sexo` y `nacimiento`; `actividad` con los pasos de un día
      iguales a los que enseña Salud (no el doble por el iPhone y el reloj); `sueno` con las noches
      del reloj y sus fases, cada una con el día en que te despiertas; `fcReposo` y `vfc` desde el
      2025-04-01, y la `estatura`.

### #16 App del Apple Watch

Hecho y probado en Docker (la lógica del reloj, en el paquete) y en el CI (compilación y capturas
del simulador del Series 10 de 46 mm). Falta lo que necesita el NAS o el reloj en la mano:

- [ ] **ios-signer instala la app del reloj** (repo `home-nas`, lo que dice #2): tras instalar la
      de iOS, si la `.ipa` firmada trae `Payload/GymCompanion.app/Watch/*.app`, empaquetarla sola
      e instalarla en el reloj por el companion proxy y `streaming_zip_conduit`; tomar el perfil de
      `Payload/GymCompanion.app/embedded.mobileprovision` exactamente (ahora hay dos); y la
      reinstalación en el reloj al renovar a los 7 días.
- [ ] **WatchConnectivity con la app instalada directamente en el reloj**: con un entreno en curso
      en el iPhone, el reloj enseña sus ejercicios; al cambiar un peso, quitar o saltar un
      ejercicio en el iPhone, el reloj se pone al día; al terminar el entreno en el iPhone, el reloj
      deja de medir y enseña el resumen (y, tras «Listo», las rutinas). Nadie documenta
      si WatchConnectivity empareja una app del reloj que no instaló el iPhone: si no, la salida es
      que el reloj lea el `db.json` de GitHub él mismo (otro adaptador del mismo `WatchModel`).

### #17 El reloj como app de entreno (HealthKit)

Hecho y probado en Docker (las reglas, los textos y el `WatchModel`) y en el CI (compilación,
firma ad hoc con los entitlements y capturas del simulador). Falta lo que necesita el reloj en la
mano:

- [ ] **plumesign activa Salud en los dos App ID** (el del iPhone y el del reloj) con los
      entitlements de cada binario, como en #3: en el log de ios-signer y en el perfil de cada uno
      (`com.apple.developer.healthkit`).
- [ ] **Los permisos de Salud**: la hoja del sistema sale en el reloj la primera vez que se empieza
      a medir, y con ellos aceptados el entreno se guarda (Fitness y Salud, con el nombre de Gym).
- [ ] **Borrar una sesión del Historial la borra de Fitness**: entrenar con el reloj, borrar la
      sesión en el iPhone (el globo dice «También se borra de Fitness»; la primera vez sale la hoja
      de permisos de Salud) y comprobar que el entreno desaparece de Fitness y de los anillos. Lo
      borra el reloj (desde el iPhone, Salud no dejaba: 2026-10-30): con la app del reloj cerrada
      debería llegarle en segundo plano; si no, al abrirla. La primera vez que se empiece a medir
      tras esta versión, el reloj vuelve a pedir permisos (ahora también para borrar); también
      al abrir la app del reloj, si falta alguno. 2026-10-30: el primer intento no borró nada
      (sin error): sin permiso de lectura, Salud no le enseña los entrenos al reloj; ahora los
      pide al abrir la app y repite lo que no encontró.
      Si sigue sin borrar, el registro del reloj dice dónde se para (subsistema
      `com.carcaret.gymcompanion`, categoría `salud`: «pedido al reloj», «recibido del iPhone»,
      «N entrenos borrados» o el error). Se lee desde el NAS con pymobiledevice3, por el mismo
      camino que `watch_install.py` (túnel del iPhone y companion proxy hasta el lockdown del
      reloj) y el servicio `OsTraceService` (`syslog()`), filtrando el proceso `GymCompanionWatch`;
      el del iPhone, igual por el túnel, proceso `GymCompanion`.
- [ ] **«Empezar» en el iPhone abre el reloj** (`startWatchApp`) con la app del reloj instalada
      directamente por ios-signer (#2). Si no la abre, se empieza en el reloj y no pasa nada más.
- [ ] **La app sigue en primer plano** al bajar y levantar la muñeca durante el entreno, y con la
      muñeca bajada: si los segundos se refrescan o solo una vez por minuto.
- [ ] **La vibración a 1:30** con la pantalla apagada, y el doble toque para el descanso.
- [ ] **Terminar en el reloj termina en el iPhone** (2026-10-31): con la app del iPhone delante,
      vuelve a las rutinas al momento; en segundo plano o cerrada, el reloj la despierta
      (`sendMessage`) y el commit «Gym Companion update» llega igual; con el iPhone lejos, al
      volver a tenerlo a tiro (`transferUserInfo`). Si no llega, el registro (categoría `salud`):
      «pedido al iPhone» o «en cola» en el reloj, «recibido del reloj» en el iPhone.
- [ ] **Terminar en el iPhone** termina también el del reloj y enseña el resumen.
- [ ] **Empezar en el reloj empieza en el iPhone** (2026-11-03): sin entreno, el reloj enseña las
      rutinas; elegir una y «Empezar» mide al momento y, con la app del iPhone delante, pasa al
      entreno de esa rutina; en segundo plano o cerrada, el reloj la despierta (`sendMessage`) y el
      entreno está empezado al abrirla; con el iPhone lejos, al volver a tenerlo a tiro
      (`transferUserInfo`, solo si sigue siendo el mismo día). Con el entreno de hoy ya terminado,
      el reloj pregunta antes de sustituirlo. Si no llega, el registro (categoría `salud`):
      «Empezar …: pedido al iPhone» o «en cola» en el reloj, «recibido del reloj» en el iPhone.
- [ ] **El descanso compartido** (#141): con el entreno en curso en los dos y la app del iPhone delante,
      empezarlo en el iPhone se ve en el reloj, y pararlo en el reloj, en el iPhone; a 1:30 vibra solo
      el reloj. Con la app cerrada en el reloj, vibra el iPhone (con la app delante). Lo que tarda en
      llegar lo dice el registro de los dos (categoría `salud`): «Descanso empezado: recibido a los N
      ms», que incluye lo que se diferencien las dos horas. Anotarlo en la issue.
- [ ] **La actividad en vivo** (#142): empezar en el iPhone, bloquearlo y ver el ejercicio abierto y el tiempo;
      «Descansar» y «Seguir» sin desbloquear, que también se ven en el reloj; sin tocar nada, a los 2:30
      vuelve el tiempo del entreno; terminar en el reloj la quita. Y empezando en el reloj con el iPhone
      bloqueado: si aparece sola o al abrir la app (según Apple, al abrirla). Lo dice el registro del
      iPhone, categoría `actividad`: «Creada» o «iOS no ha dejado crearla». Anotarlo en la issue.
- [ ] **La música**: la página de la izquierda controla lo que suena en el iPhone y la corona sube y
      baja el volumen.
