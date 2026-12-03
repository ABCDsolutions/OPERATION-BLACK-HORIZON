# ADR-0021: Assets CC0 externos para texturas, disparos, pasos y ambientes

- Estado: Aceptado (2026-12-03). Sustituye en parte a ADR-0019 (que siga lo generado sólo donde no hay CC0).

## Contexto
ADR-0019 generó texturas y sonidos propios porque el entorno en la nube bloqueaba las webs de assets CC0. En un PC del
usuario sí hay acceso a ambientCG y OpenGameArt (Kenney y Sonniss siguen respondiendo 403; Freesound exige cuenta).
Las grabaciones reales de disparos y ambientes son mucho más creíbles que la síntesis.

## Decisión
- **Sólo CC0 1.0**, comprobado en la página de cada recurso y en el contenido del archivo descargado. Si el archivo
  trae un aviso de licencia distinto de la etiqueta de la web, el recurso se descarta.
- **Texturas**: PBR 1K de ambientCG en `assets/textures/cc0/<clave>_{albedo,normal,roughness}.jpg` (normales OpenGL,
  las que usa Godot). `map_builder._tex_mat` las prefiere si existen; si no, usa las PNG generadas (hoy sólo hojas).
  Las teselas no cuadradas se repiten hasta ser cuadradas para que la proyección triplanar no las estire.
- **Sonidos**: se sustituyen **en la misma ruta** (`assets/audio/sfx/<nombre>.wav`) para no tocar código ni ajustes
  de importación (bucles). Mono, 44,1 kHz (efectos) o 22,05 kHz (ambientes), y nivelados al pico (efectos) o al RMS
  (ambientes) del sonido generado al que sustituyen, para que la mezcla no cambie.
- Los originales no se versionan; `tools/prepare_cc0_assets.py` deja escrito qué archivo y qué tramo se usó y permite
  repetirlo. Los generadores propios saltan los nombres sustituidos.

## Consecuencias
- +22 MB de texturas en el repositorio y en el build (1K JPG; en VRAM se comprimen a S3TC/BPTC como antes).
- Ningún sonido se ha escuchado todavía: la selección se hizo por descripción y forma de onda (TEST_PLAN §13).
- Recarga, cerrojo, impactos, puerta, vendaje y radio siguen sintetizados hasta encontrar grabaciones CC0 que se
  puedan identificar sin escucharlas.
