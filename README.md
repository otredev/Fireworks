# Fireworks

A realistic fireworks simulator for Android and Windows, built with Godot 4.7.
New fireworks are delivered through Firestore, with no app update needed.

The interface is available in English and Spanish. It follows the device language, or you can choose one in Settings.

## Features

- 23 built-in fireworks. Every spark slows down, falls, cools and burns out on its own
- Automatic show, favorites and search
- Backgrounds: starry sky, lake, city, your own image, or the live camera (mobile only)
- Slow motion, three quality levels, and a clean mode that hides the controls for screen recording
- New fireworks, dot-drawn figures and fully custom effects, delivered online

## Getting started

1. Install [Godot 4.7](https://godotengine.org/download) or later.
2. Import `project.godot`.
3. Press F5.

## Controls

| Action | PC | Mobile |
|---|---|---|
| Launch | Click | Tap |
| Open the menu | M | ☰ button |
| Start or pause the show | Space | Top-right button |
| Change the background | B | Menu > Background |
| Hide the controls | H | Menu > Settings |
| Launch with or without rockets | Menu > Settings | Menu > Settings |
| Image style | Menu > Settings | Menu > Settings |
| Bring the controls back | H | Back, or hold three fingers for one second |
| Full screen | F11 | |

Image styles:

- **Natural**: the default look.
- **Cinema**: warm highlights, cool shadows, film grain and a darker frame.
- **Realistic**: softer colors, faint smoke threads from each star, and imperfections such as tilted shapes, uneven bursts and stars that fail to light.

The show uses whatever is selected: all fireworks, favorites only, or a single type.

## Project structure

| File | Contents |
|---|---|
| `main.gd` | Simulation, backgrounds, sound and show |
| `tipos.gd` | Built-in fireworks and their values. To add one, copy a block |
| `efectos.gd` | Loader for effects that bring their own code |
| `remoto.gd` | Downloads and validates the Firestore data |
| `menu.gd` | Side menu and search |
| `idioma.gd` | English translations. To add a language, copy the table |
| `icono.gd` | Icons, drawn in code |
| `camara.gd` | Camera and gyroscope on mobile |
| `shaders/` | Sparks, smoke, backgrounds and glow |
| `efectos/` | Online effects: readable `.glsl` and ready-to-paste `.txt` |

## Building for Android

The export preset is in `export_presets.cfg`, with camera and internet permissions.

1. In the Godot editor settings, set up the export templates, the Android SDK and a JDK.
2. Go to **Project > Export > Android**.

APKs are not stored in this repository; they belong in Releases. The signing key is not here either.
Keep it somewhere safe: without it, new versions cannot be installed over existing ones.

## Online fireworks

The app reads the `publico` collection on startup, and when you tap **Settings > Check for new fireworks**.
It keeps a local copy for offline use. Invalid entries are skipped and listed in Settings.

### Firebase setup

The Firebase project is set by `PROYECTO` in `remoto.gd`. For your own version, create a project
and publish these rules, which let everyone read but only allow writing from the console:

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /publico/{doc} {
      allow read: if true;
      allow write: if false;
    }
  }
}
```

The keywords below are in Spanish because that is what the app expects.

### `fuegos` document: variations and figures

One string field per firework. The field name is the firework's name.

```
Rosa gigante = base: Crisantemo; color: rosa; tamaño: 130
Árbol        = dibujo: ..V..|.VVV.|VVRVV|..N..; tamaño: 90; categoría: Navidad
Medusa       = oculto
```

| Keyword | Meaning | Values |
|---|---|---|
| `base` | Built-in firework to copy everything else from | Its name |
| `color`, `color2` | Start and end color | `rojo`, `naranja`, `amarillo`, `verde`, `cian`, `azul`, `violeta`, `rosa`, `oro`, `plata` or `#RRGGBB` |
| `tamaño` | Radius | 20 to 170 |
| `chispas` | Number of sparks | 4 to 700 |
| `duración` | Seconds each spark lasts | 0.5 to 7 |
| `estela` | Trail length, in seconds | 0.05 to 2.5 |
| `grosor` | Spark thickness | 0.2 to 3 |
| `brillo` | Brightness | 1 to 20 |
| `brillo estela` | Trail brightness | 0.2 to 5 |
| `polvo` | Golden glitter in the trail | 0 to 1 |
| `caída` | Gravity | 0 to 60 |
| `freno` | Air drag | 0.4 to 5 |
| `parpadeo` | Strobe | 0 to 1 |
| `desorden` | Irregularity | 0 to 0.6 |
| `centro` | Share of sparks in the core | 0 to 0.8 |
| `remolino` | Swarming motion | 0 to 40 |
| `crepita` | Crackling at the end | `sí` |
| `volumen` | Loudness of the explosion (1.13+) | 0 to 2 |
| `tono` | Pitch of the explosion, lower is deeper (1.13+) | 0.5 to 2 |
| `categoría` | Menu section | Any text |
| `en` | Name shown when the app is in English | Up to 24 characters |
| `busca` | Extra search words | Any text |
| `desde`, `hasta` | Only show between these dates, every year | `12-15`, `01-06` (month-day) |
| `oculto` | Hide a built-in firework | No value |

**Roman candles** (`base: Vela romana`) also accept:

| Keyword | Meaning | Values |
|---|---|---|
| `bolas` | Number of shots | 1 to 30 |
| `ritmo` | Seconds between shots | 0.15 to 3 |
| `cola` | Tail length | 0.3 to 5 |
| `explota` | Aerial firework each shot bursts into | Its name |

With `explota`, `tamaño` sets the size of each burst.

**Figures** (`dibujo`) are rows separated by `|`. A dot is an empty space and each letter is a spark:

| Letter | Color | Letter | Color |
|---|---|---|---|
| `R` | Red | `P` | Silver |
| `V` | Green | `C` | Cyan |
| `A` | Blue | `S` | Pink |
| `M` | Violet | `L` | Yellow |
| `O` | Gold | `N` | Orange |

`X` uses the firework's own color.

### `efectos` document: fully custom effects

For fireworks with entirely new behavior, such as the handheld sparkler. Requires app version 1.11 or later.

One string field per effect. The value is the full contents of a `.txt` file from `efectos/`,
in the form `options ### code`. The options also accept `en` for the English name and,
from version 1.13, `sonido2` for later sounds (`sonido2: crepitar 1.9, estallido1 1.1 0.2`: sound, second, size), `volumen` and `tono`
as in the table above, and `cohete: sí` to launch a rocket first. From version 1.15, `cintas` adds finely detailed trails, and a negative
`tam` draws textured smoke. The format is documented in `efectos.gd`.

### `espectaculos` document: custom shows

One string field per show, with steps separated by `;`:

```
second, firework, position (-1 to 1), height (60 to 260), size
```

### `config` document: notices and updates

| Field | Use |
|---|---|
| `aviso` | Message shown once to each user |
| `aviso en` | The same message in English |
| `version` | Latest version available |
| `enlace` | `https` download link, offered when `version` is newer than the installed one |
