# Simulador de Qubits — Tiny Tapeout (TTSKY26c)

Simulación digital (no cuántica real) de dos qubits independientes y un par entrelazado, con
colapso probabilístico basado en LFSRs. Ver [docs/info.md](docs/info.md) para la explicación
completa de funcionamiento y pruebas.

Módulo top: `tt_um_mariavictoriaalm_qubit_sim` (repo/usuario: mariavictoriaalm).

Prototipado originalmente en Wokwi (ver carpeta `wokwi_original/`) y adaptado a la plantilla
oficial de Tiny Tapeout (`ttsky-verilog-template`) para poder generar el netlist/GDS con
LibreLane y enviarlo a fabricación.

## Estado

- [x] Módulo renombrado de forma única (`tt_um_mariavictoriaalm_qubit_sim`)
- [x] Bug de escala de probabilidad corregido (superposición ahora da ~50/50, verificado por
      simulación: 125/250)
- [x] Reset asíncrono con valor constante + carga síncrona (sin advertencias de Yosys)
- [x] Cabe holgadamente en 1 tile (1x1): ~164 celdas sintetizadas vs. ~1000 disponibles
- [x] Tests de cocotb pasando (reset, estado definido determinista, superposición 50/50)

## Qué falta antes de enviarlo

1. Crear el repositorio en GitHub (p. ej. bajo `mariavictoriaalm`) y subir este contenido.
2. Revisar que la Action de GitHub (pestaña *Actions*) termine en verde (test + gds + docs).
3. Enviarlo desde https://app.tinytapeout.com antes del cierre del shuttle **TTSKY26c**
   (**7 de septiembre de 2026**).

---
Plantilla original: https://github.com/TinyTapeout/ttsky-verilog-template
