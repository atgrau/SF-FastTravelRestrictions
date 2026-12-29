# Publicación 3.1 en Nexus (mod 9155)

Textos para copiar en inglés. Pasos en orden.

## 1. Files → Upload

- **Archivo:** `release/3.1/SF_FastTravelRestrictions_3.1.zip`
- **Name:** `Fast Travel Restrictions`
- **Version:** `3.1`
- **Category:** Main Files
- **Update mod version:** sí, a `3.1`
- **Nueva versión de:** Fast Travel Restrictions 3.0 (que pase a Old versions)
- **Description:**
  > Five modes, from Permissive to Simulation. Shortcuts are charged in credits or health, or blocked. English, Spanish, French, German and Italian.

### Archivo opcional: Orbit Lock

- **Archivo:** `release/3.1/SF_FastTravelRestrictions_OrbitLock_1.2.zip`
- **Name:** `Orbit Lock (optional, requires SFSE)`
- **Version:** `1.2`
- **Category:** Optional Files
- **Update mod version:** no
- **Nueva versión de:** la que haya publicada, 1.0 o 1.1 (que pase a Old versions)
- **Description:**
  > Optional. Requires SFSE. Blocks unauthorized star map jumps before they happen: landing on a planet you are not orbiting (Simulation), leaving a planet from the ground (Immersive and Simulation), and setting a course that the mode does not allow. For game version 1.16.244. English, Spanish, French, German and Italian.

## 2. Description

- **Detailed description:** pega `description.bbcode` entero. El resumen corto no cambia.

## 3. Images

- **Miniatura, header y galería:** `images/title.png`
- **Tabla de modos, nueva:** `images/modes_en.png`
- **Tabla de costes, nueva:** `images/cost_en.png`
- **Orbit Lock, nueva:** `images/take_off_first_en.png` (en español: `take_off_first_es.png`)
- **Orbit Lock 1.2, nuevas:** `images/undock_first_en.png` y `images/cruise_mode_en.png` (en español: `_es.png`)
- Borra las imágenes con la etiqueta 3.0 o 3.1. Las nuevas no llevan versión y sirven para las próximas.

## 4. Changelog (versión 3.1)

```
- New option: Fast travel on foot. Per mode (as before) or Always allowed: in Immersive and Simulation it is charged instead of blocked on planets, also from inside your landed ship. In stations it is still blocked.
- Changed: takeoff and space travel fees now add half your ship's mass, instead of half its max cargo capacity.
- Fixed: trips are charged by the options set when they started. Changing the mode mid-trip could cause a 10,000 credit surcharge or a free trip.
- Fixed: in Immersive and Simulation, fast travel on foot is now also blocked inside stations and in your docked ship, as on a planet.
- Clearer texts in the options, the Help menu and the tables: skipping a step is what costs, doing it yourself is always free.
- Orbit Lock 1.2 (optional file): also refuses to leave a planet with the star map while you are on the ground or in a station, in Immersive and Simulation, and to set a course that the mode does not allow.
```

## 5. Después de publicar

- Comprueba la página como visitante: imágenes, descarga y que los dos zips bajan bien.
