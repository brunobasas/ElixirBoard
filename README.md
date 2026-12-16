# ElixirBoard

Addon para WoW Forever. Un panel con los elixires de banda por grupos (tabla de Wowhead «Stat / Pick One / Notes»):

- Una fila por grupo; solo las de tu rol (lanzador, melee, tanque, sanador, distancia), según tu especialización, que se preselecciona por el árbol de talentos con más puntos y se puede cambiar en el selector del panel (Disciplina, Sagrado, Sombra...). Dentro de cada fila, solo los objetos que te sirven (p. ej. Shadow Power para un sacerdote sombra, nunca Frost Power), de mejor a peor.
- Botón arriba a la derecha: modo pequeño, una columna con el estado y un icono por fila. Clic derecho en un icono lo fija como el que se ve en el modo pequeño.
- Intelecto Arcano o Espíritu Divino puestos: la fila sale con ✓ y el icono del hechizo.
- Además de elixires: frascos, aceites y piedras, venenos (pícaro), comida, alcohol, Zanza, una fila de pociones (comparten reutilización) y otra de piedras de salud, runas y gemas. Las situacionales (protecciones, Acción Libre, Spellblasting) se activan en las opciones.
- Botón del minimapa (una poción): clic muestra u oculta el panel, clic derecho abre las opciones.
- Opciones (clic derecho en el botón del minimapa o `/eb opciones`): rol, filas a la vista, situacionales, cuenta atrás, esconder lo que no llevas, esconder en combate, bloquear y tamaño.
- Cada objeto, como en la bolsa: en color con su número si lo llevas, en gris si no.
- Borde verde: ese buff está activo. Si un objeto choca con un buff que ya tienes, lo dice su tooltip.
- Icono de estado por fila: ✓ activo, ? lo llevas pero no está activo, ✗ no llevas ninguno.

`/eb` muestra u oculta el panel. Solo en la copia local (Dev.lua, no se publica): `/eb test <rol> [clase]` enseña el panel de otro rol o clase, `/eb test off` vuelve.  `/eb demo` finge que llevas y tienes puesto de todo (para capturas), `/eb demo off` vuelve. `/eb opciones` abre las opciones. `/eb compra` (o `/eb shop`) crea la lista «ElixirBoard» en Auctionator con el recomendado de cada fila; con la subasta abierta sale además un botón de moneda junto al de plegar. `/eb scan` lista los consumibles de tus bolsas que el panel no conoce (con su ID). `/eb reset` lo vuelve a poner en el centro.

*ElixirBoard was developed with AI assistance (Claude by Anthropic); every change is reviewed and tested in game by the author.*

## Probarlo en el juego

Enlaza la carpeta en Interface\AddOns (cmd como administrador):

    mklink /J "<carpeta de WoW Forever>\Interface\AddOns\ElixirBoard" "C:\Users\bruno\Documents\GitHub\Addons\ElixirBoard"

## Pruebas

    pip install lupa
    python tools/run_tests.py

## Datos

`Data.lua`: grupos, objetos (IDs de Forever sacados de los datos de Crafter's Journal) y filas por rol.
El buff de cada objeto se busca en el juego con `GetItemSpell`, así que no hay lista de hechizos aparte.

## Support

I'm a solo developer building and maintaining ElixirBoard in my free time. If it saved you a wipe, you can [☕ buy me a coffee](https://buymeacoffee.com/brunobasas). It's always free, and it always will be. (Only here and on CurseForge: Blizzard's add-on policy doesn't allow donation requests inside the game.)

## Publicar

Al subir una etiqueta `vX.Y.Z` a GitHub, `.github/workflows/release.yml` empaqueta el addon
(BigWigsMods/packager, según `.pkgmeta`) y lo sube a CurseForge con las notas de la sección
`## X.Y.Z` de `CHANGELOG.md`. Antes, sube `## Version` del .toc y añade su sección al CHANGELOG. Necesita el secreto `CF_API_KEY` en el repo y el ID del proyecto
en `## X-Curse-Project-ID` del .toc. Textos de la página: `docs/CURSEFORGE.md`.
