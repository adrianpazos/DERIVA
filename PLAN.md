# DERIVA

> Plan de diseño. La versión 0.1.0 ya se juega de inicio a fin. Lo que sigue está en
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
| 0.2.0 | Ajustes de dificultad, duración, sonido y control con jugadores reales |
| 0.3.0 | Más variedad: enemigos, armas, mejoras y tipos de sala |
| 0.4.0 | Más profundidad: varios sectores y mejoras permanentes |
| 1.0.0 | Versión estable, con demo web |
