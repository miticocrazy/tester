# MacView para OpenNOW 1.0.7 · Windows x64

Adaptación experimental en código fuente. No es un instalador. No hay que abrir ni modificar los instaladores de Descargas. Las fuentes base son https://github.com/OpenCloudGaming/OpenNOW/commit/d35b8af15f2cff0513dd2aef1353d40f75a36940 y la referencia visual es https://github.com/OpenCloudGaming/OpenNOW-Mac/blob/main/docs/screenshots/catalog.png.

## Generar el ZIP portátil y el instalador con GitHub Actions

1. En un repositorio propio vacío coloca el **contenido** de MacView en la raíz, incluida la carpeta .github. El repositorio debe contener .github/workflows/macview.yml y Aplicar.ps1 al mismo nivel que overlay. No se necesitan credenciales de NVIDIA.
2. En la rama predeterminada abre Actions → OpenNOW MacView x64 → Run workflow. Comprueba antes tu cuota de minutos para Windows. El proceso descarga las fuentes oficiales fijadas, aplica cinco archivos QML y cambia el idioma predeterminado del juego a es_ES, compila y comprueba el empaquetado. No publica versiones.
3. Si termina en verde, elige OpenNOW-MacView-x64-portable u OpenNOW-MacView-x64-installer en Artifacts. El instalador puede sustituir OpenNOW oficial. Para el portátil, sigue estos pasos. Extrae los dos ZIP anidados por completo. Busca bin/OpenNOW.exe. Es una compilación personal sin firma.
4. Para probar con ajustes separados, abre PowerShell dentro de la carpeta que contiene bin y ejecuta:

```powershell
$env:OPENNOW_DATA_DIR = Join-Path $PWD 'DatosMacView'
.\bin\OpenNOW.exe
```

Cierra antes cualquier otra instancia. La opción de datos separados no garantiza que Qt aísle sus preferencias. Para volver al original cierra la copia y abre la aplicación oficial. No actualices la copia desde el cliente si deseas conservar los cambios.

## Aplicación local alternativa para desarrolladores

Usa una copia limpia de las fuentes, con Git y PowerShell desde MacView.

```powershell
git clone https://github.com/OpenCloudGaming/OpenNOW.git original
git -C original checkout --detach d35b8af15f2cff0513dd2aef1353d40f75a36940
./Aplicar.ps1 -Source ./original
```

Compila siguiendo original/opennow-qt/README.md y el flujo adjunto. El script comprueba los cinco originales antes de escribir en la copia. No lo ejecutes sobre una instalación.

## Prueba de la adaptación

- En escritorio selecciona Nocturne y modo oscuro. Ctrl+B pliega la barra. El botón de menú vuelve a abrirla. F10 cambia a la vista de consola original.
- Prueba las flechas y Entrar, el cambio de portada, Jugar, Ver detalles, Tienda y Ver todo. Las novedades proceden del catálogo de altas recientes, sin filtro de fecha por jueves.
- Comprueba las filas con una biblioteca grande y otra vacía. Mantenimiento aparece solo cuando la variante seleccionada lo indica. No hay sondeo ni avisos en segundo plano.
- Ajusta el mando en Configuración. Haz clic derecho en una carátula de Inicio y guarda los valores. Puedes recuperar el intercambio A/B, ambas zonas muertas y la vibración. Aplicar cambia los ajustes globales hasta que los vuelvas a modificar. Borrar un perfil no deshace su aplicación.
- Los textos nuevos están en español. Las demás pantallas conservan las traducciones del cliente. El idioma del juego se inicializa a es_ES en perfiles nuevos. En perfiles ya creados elige Ajustes → Controles → Idioma del juego → Español (España) antes de abrir otra sesión. El audio depende también del juego y de la tienda.

## Alcance

Se han verificado las fuentes, la copia, el rechazo de originales alterados y la normalización de valores de mando. La compilación, el renderizado, el inicio de sesión y el juego real quedan sin probar. No incluye remapeo completo, carga automática por juego, Remote Co-Op, teclado virtual, MetalFX ni el motor de Apple. Conserva el núcleo de Windows. Las vistas de ajustes, consola y biblioteca completa mantienen el diseño base.

Código derivado de OpenNOW y flujo adaptado de qt-build.yml, con licencia MIT adjunta. Proyecto independiente.
