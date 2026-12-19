# GameBridge 0.2.0 — OberonRemote
Cliente iOS experimental (servidor WebSocket desde el punto de vista de la red). Compatible por diseño con el protocolo fuente de OberonRemote 1.2.0. No utiliza DSU.

## Compilar desde Windows
Sube el contenido de esta carpeta, incluida .github, a un repositorio GitHub. En Actions ejecuta Compilar GameBridge. Descarga el artefacto IPA sin firmar y utiliza una herramienta de firma compatible con tu iOS. No se ha comprobado la compilación con el SDK de Apple ni la firma. El repositorio de modificaciones derivadas debe ser público según la licencia original.

## Uso
Conecta los mandos en Ajustes > Bluetooth. Abre GameBridge, inicia el servidor, mantén la pantalla abierta y conecta OberonRemote en Xbox a la IP indicada, puerto 26401 (ws://IP:26401). Usa una red privada de confianza. El protocolo no tiene autenticación ni cifrado.

## Límites
Cuatro mandos remotos: el receptor original procesa cuatro bloques de 25 bytes. El primer bloque siempre tiene cabecera FF, incluso sin mando, tal como el original. La versión 1.1.0.0 del receptor no se ha probado. No se garantiza compatibilidad con juegos que bloqueen entradas sintéticas. iOS puede limitar los mandos físicos simultáneos. No hay medición de latencia, perfiles completos ni indicador de batería todavía.

## Pruebas
swiftc Sources/Protocol.swift Tests/main.swift -o test && ./test

## Créditos
Protocolo basado en OberonRemote de SamsidParty: https://github.com/SamsidParty/OberonRemote . Véase LICENSE-Oberon.txt. No publicar en Microsoft Store. El código fuente de las modificaciones debe estar disponible públicamente según dicha licencia.
