# DERIVA

> Plan de diseño. La versión 0.2.0 ya se juega de inicio a fin. Lo que sigue está en
> la sección 9.

Roguelike de acción 2D visto desde arriba, en una estación espacial abandonada.

## 1. La idea

Despiertas en una estación a la deriva. Las máquinas de mantenimiento se volvieron hostiles.
Avanzas sala por sala, mejoras tu equipo y destruyes el núcleo que las controla.
Si mueres, empiezas de nuevo en una estación distinta.

**Lo que debe sentirse bien, en orden de importancia:**

1. Moverse, esquivar y disparar.
2. Que cada partida sea diferente por las salas y las mejoras.
3. Querer jugar "una más": partidas de 10 a 15 minutos.

## 2. Cómo se juega

**Ciclo de una partida:** entrar a una sala → se cierran las puertas → limpiar enemigos →
elegir recompensa → escoger la siguiente puerta → jefe → siguiente sector.

| Acción | Control |
|---|---|
| Moverse | WASD |
| Apuntar | Ratón |
| Disparar | Clic izquierdo |
| Esquivar (invulnerable un instante) | Espacio |
| Interactuar | E |

## 3. Alcance de la versión 1.0

| Elemento | Cantidad |
|---|---|
| Sectores | 1, con 12 salas, incluido el jefe |
| Plantillas de sala | 10 |
| Enemigos | 3 y un jefe |
| Armas | 3: pistola, escopeta, láser |
| Mejoras | 12 |
| Pantallas | Menú, juego, pausa, fin de partida |

**Enemigos**

- **Dron:** te persigue y golpea de cerca.
- **Torreta:** no se mueve y dispara ráfagas.
- **Embestidor:** avisa, carga en línea recta y queda aturdido si choca.
- **Jefe, el Núcleo:** dos fases que combinan patrones de disparo y llamada de drones.

**Ejemplos de mejoras:** más cadencia, balas que rebotan, disparo doble, esquive que daña,
escudo por sala limpia, más daño con poca vida.

**Fuera de la 1.0:** multijugador, historia larga, mejoras permanentes, más sectores,
versión móvil. Cualquier idea nueva se anota en la sección 8 y no se programa todavía.

## 4. Decisiones técnicas

- **Motor:** Godot 4.7.2, ya instalado. No se cambia de versión a mitad del proyecto.
- **Lenguaje:** GDScript, por ser sencillo y el mejor integrado con el motor.
- **Renderizador:** Compatibility, para poder publicar una demo web.
- **Resolución base:** 640×360, escalada, con pixel art de 16×16.
- **Arte:** sprites, sonido y música generados con código, sin recursos de terceros.

### Carpetas

```text
deriva/
├── project.godot
├── scenes/     escena principal
├── scripts/    core, components, data, entities, world, ui
├── data/       armas y mejoras (archivos .tres)
├── assets/     audio generado
├── tools/      generador de audio
└── tests/      pruebas y bot
```

### Ideas clave de la arquitectura

- **Componente `Health`:** el mismo para el jugador, los enemigos y el jefe.
- **Colisiones por cuadrícula:** sin motor de físicas; más simple y fácil de probar.
- **Datos separados del código:** cada arma y mejora es un `Resource`. Agregar una nueva
  debería ser, casi siempre, crear un archivo y no tocar la lógica.
- **Máquina de estados:** los enemigos pasan por perseguir → avisar → atacar → aturdido.
- **Señales:** la interfaz escucha "cambió la vida"; el jugador no conoce la interfaz.
- **Semilla:** el mapa se genera a partir de un número, así una partida se puede repetir
  para encontrar errores o compartirla.

### Generación del mapa

1. Colocar la sala inicial en una cuadrícula.
2. Agregar salas vecinas al azar hasta llegar a 12.
3. Medir la distancia de cada una al inicio.
4. Poner al jefe en la más lejana y el tesoro en una sin salida.
5. Asignar a cada sala una plantilla que tenga las puertas correctas.

Las salas se diseñan a mano y su orden es aleatorio: hay variedad sin salas injustas.

## 5. Etapas

| Etapa | Estado |
|---|---|
| 0. Base: proyecto, repositorio, controles | Hecha |
| 1. Control: movimiento, disparo, esquive | Hecha |
| 2. Combate: vida, daño, enemigos | Hecha |
| 3. Estación: salas, puertas, generador, minimapa | Hecha |
| 4. Partida: armas, mejoras, jefe | Hecha |
| 5. Pulido: arte, sonido, efectos, menús | Hecha |
| 6. Publicar: README con GIF, demo web, balance con jugadores | En curso |

## 6. Cómo trabajamos

Adrián dirige el diseño, juega y decide qué cambiar.

## 7. Riesgos

| Riesgo | Cómo se evita |
|---|---|
| Querer agregar de todo | Respetar el alcance de la sección 3 |
| Que el arte frene el avance | Sprites pequeños hechos con código |
| Que el generador cree mapas imposibles | Pruebas automáticas con muchas semillas |
| Que el combate se sienta plano | Ajustar con las impresiones de cada partida |

## 8. Ideas para después de la 1.0

- Más sectores: hidroponía, reactor, laboratorio.
- Mejoras permanentes entre partidas.
- Reto diario con la misma semilla para todos.
- Cooperativo.

## 9. Ruta de versiones

| Versión | Objetivo |
|---|---|
| 0.1.0 | Primera versión jugable de inicio a fin |
| 0.2.0 | Salas más intensas y con vida: ambientes, objetos, sobrecarga, enemigos y minijefe |
| 0.3.0 | Más opciones: armas y mejoras nuevas, algunas raras |
| 0.4.0 | Más mundo: salas especiales (tienda, retos, eventos) y un segundo sector |
| 0.5.0 | Mejoras permanentes entre partidas |
| 1.0.0 | Versión estable, con demo web |

## 10. Plan de la 0.2.0: "Más máquinas"

**Lo que dijo la primera partida:** la dificultad está bien, pero las salas son muy grandes
para tan pocos enemigos y el juego se vuelve repetitivo.

**Meta:** más acción en menos espacio, sin que el juego sea más difícil.

### Salas más intensas

- Tres tamaños: pequeña (28x14 celdas), mediana (32x16) y grande (40x20, la actual).
- La cámara se acerca en las salas chicas, así todo se ve más grande.
- La siguiente oleada llega cuando queda un enemigo, sin ratos vacíos.
- Más enemigos por oleada, según el tamaño de la sala.
- 11 plantillas nuevas: 5 pequeñas y 6 medianas. Con las grandes suman 21.
- Cada partida mezcla 3 salas pequeñas, 4 medianas y 2 grandes.

### Salas con vida

Después de probar la etapa 1, las salas aún se sentían vacías y al juego "le faltaba algo".

- **4 ambientes:** Mantenimiento, Hidroponía, Fundición y Dormitorios, con su color y objetos.
- **Cajas** que se rompen y **barriles** que explotan: sirven de cobertura y de arma.
- **Fragmentos:** los sueltan los enemigos y las cajas, y cargan la **sobrecarga** (F), una
  onda que borra las balas y daña a todos.
- Cada sala combina drones con dos tipos de enemigo más, para que no se sientan iguales.

### Enemigos

| Enemigo | Qué hace | Cómo se vence |
|---|---|---|
| Francotirador | Te marca con un láser y lanza un disparo muy rápido | Cubrirse o esquivar al destello |
| Divisor | Al morir se parte en dos más pequeños y veloces | Elegir bien cuándo destruirlo |
| Escudero | Avanza con un escudo que bloquea las balas de frente | Rodearlo o atravesarlo con el esquive |
| **Capataz** (minijefe) | Golpea el suelo, lanza ondas y llama drones | Castigarlo cuando queda atascado |

El Capataz ocupa una sala a mitad del mapa.

### Armas y mejoras (pasan a la 0.3.0)

- **Lanzagranadas:** lento, con explosión en área.
- **Arco eléctrico:** corto alcance; la descarga salta entre enemigos.
- El Capataz dará una mejora rara garantizada.
- El depósito ofrece 2 armas al azar de las 4 disponibles.
- **8 mejoras nuevas**, 4 de ellas raras, que cambian la forma de jugar:
  - Reacción en cadena: los enemigos explotan al morir.
  - Dron aliado: te sigue y dispara solo.
  - Reflejos: esquivar una bala por poco ralentiza el tiempo un instante.
  - Doble esquive: guardas dos cargas.

### Etapas

| Etapa | Resultado |
|---|---|
| 1. Salas (hecha) | Tamaños, cámara y nuevo ritmo de oleadas. **Prueba de Adrián** |
| 2. Enemigos y ambientes (hecha) | Los tres nuevos y el Capataz. **Prueba de Adrián** |
| 3. Publicación (hecha) | Historial de cambios, README, GIF y Release |

### Cómo sabremos que está lista

- Adrián ya no siente las salas vacías ni repetitivas.
- La dificultad se mantiene: el bot recibe golpes parecidos a los de la 0.1.0 (de 2 a 11).
- Ninguna partida automática se atasca y todas las pruebas pasan.

**Fuera de la 0.2.0:** tienda, retos, eventos y segundo sector. Van en la 0.4.0.
