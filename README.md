# Deriva

Roguelike de acción 2D en una estación espacial abandonada, hecho con **Godot 4.7** y GDScript.

![Partida de Deriva](docs/deriva.gif)

Las máquinas de mantenimiento despertaron. Limpia sala por sala, elige mejoras y destruye
el Núcleo que las controla. Si mueres, la siguiente estación será distinta.

> **Versión 0.1.0, en desarrollo.** Se juega de inicio a fin, pero el contenido y la
> dificultad seguirán cambiando. Consulta el [historial de cambios](CHANGELOG.md).

## Características

- **Estaciones generadas al azar:** 12 salas por partida a partir de una semilla. La misma
  semilla siempre da el mismo mapa.
- **3 armas y 12 mejoras** que se combinan entre sí: balas que rebotan, atraviesan o persiguen,
  esquives que dañan, escudos…
- **3 enemigos y un jefe** con dos fases y cinco patrones de ataque.
- **Todo creado con código:** los sprites se escriben como texto y los sonidos y la música
  salen de un script de Python. No usa recursos de terceros.

| Menú | Jefe |
|---|---|
| ![Menú](docs/menu.png) | ![Jefe](docs/jefe.png) |

## Controles

| Acción | Tecla |
|---|---|
| Moverse | WASD o flechas |
| Apuntar y disparar | Ratón, clic izquierdo |
| Esquivar | Espacio, Shift o clic derecho |
| Sobrecarga (con la barra llena) | F |
| Tomar un arma | E |
| Cambiar de arma | Q, rueda o 1-3 |
| Ver el mapa | Tab |
| Pausa / pantalla completa | Esc / F11 |

## Cómo jugarlo

**En Windows:** descarga el `.zip` desde la sección **Releases** de este repositorio,
descomprímelo y abre `Deriva.exe`.

**Desde el código:** abre `project.godot` con Godot 4.7 y pulsa F5.

## Cómo está hecho

```text
scenes/main.tscn        única escena; el resto se construye desde código
data/                   armas y mejoras: un archivo .tres cada una
scripts/core/           generador de mapas, plantillas de sala, estadísticas, arte
scripts/world/          sala, reglas del combate y efectos
scripts/entities/       jugador, enemigos, jefe, balas y objetos
scripts/ui/             interfaz y menús
tests/                  pruebas y un bot que juega partidas completas
```

- **El mapa es un árbol:** cada sala se conecta con la que la originó, así la más lejana
  siempre es un callejón sin salida, que se reserva para el jefe.
- **Las salas se dibujan por cuartos:** cada plantilla define una esquina y se refleja.
- **Los enemigos rodean muros** con un campo de distancias calculado desde el jugador.
- **Agregar una mejora no requiere programar** si usa estadísticas existentes: basta con
  copiar un archivo de `data/upgrades` y cambiar sus valores.

## Pruebas

```text
godot --headless --path . --import
godot --headless --path . res://tests/run_tests.tscn
godot --headless --fixed-fps 60 --path . res://tests/run_controls.tscn
godot --headless --fixed-fps 60 --path . res://tests/playthrough.tscn -- --seeds=1-5
```

La primera valida 1500 mapas y todas las plantillas; la segunda, controles y menús; en la
tercera un bot juega partidas enteras para detectar atascos y medir la dificultad.

Los sonidos se regeneran con `python tools/gen_audio.py`.
