# Verificación de escenarios

**Fecha:** 16/12/2026

**Entorno**

- **Dispositivo principal:** emulador Android Pixel 8 Pro, con una copia en modo *release* del código actual (identificador `com.example.tracker_car.verif`, para no reemplazar la app instalada).
- **Segundo dispositivo:** la misma app compilada para web, en un navegador sin ventana. No se usaron dos teléfonos.
- **Sensor real:** no hubo teléfono físico. Donde dice "sensor real" es el **acelerómetro virtual del emulador**, leído por la app en modo "Lectura real".
- **Simulador:** el panel de la app (interruptor, deslizador y botón "Simular frenazo").
- **Horas:** el emulador muestra UTC (9:45 PM) y la web la hora local (4:45 PM).

## Resultados

| Escenario | Cómo comprobé | Resultado | Evidencia |
|---|---|---|---|
| **Rol: entrar con un rol** | No interviene el sensor. En el emulador abrí el inicio y pulsé "Entrar como conductor" y, más tarde, "Entrar como supervisor". Cada botón abrió su pantalla. | Cumple | [inicio](evidencias/01_inicio_dos_botones.png), [conductor](evidencias/03_conductor.png), [inicio en web](evidencias/00_web_inicio.png), [supervisor](evidencias/17_supervisor_android_ruta.png) |
| **Rol: salir** | No interviene el sensor. Con el conductor enviando posiciones en el emulador, pulsé "Salir" y consulté la tabla `positions`. | Cumple | [inicio tras salir](evidencias/16_salir_vuelve_al_inicio.png). La última posición es de las 21:45:33 y a las 21:46:21 no había entrado ninguna más (antes llegaba una cada 15 s). |
| **Frenazos ESC1: lectura del sensor** | **Sensor real (virtual):** cambié la aceleración del emulador y la lectura pasó de 0.0 a otros valores, con la etiqueta "Lectura real". **Simulador:** activé el modo simulado y moví el deslizador hasta 3.2, con la etiqueta "Lectura simulada". | Cumple | [real](evidencias/09_lectura_real_en_movimiento.png), [simulada](evidencias/11_lectura_simulada_deslizador.png) |
| **Frenazos ESC2: frenazo aislado** | **Sensor real (virtual):** provoqué un pico de aceleración en el emulador, sin frenazos previos en esta sesión. Se guardó con 7.1 m/s² y posición, con `source = real` e `is_dangerous = false`, y no se creó ningún mensaje del sistema. | Cumple | [frenazo guardado](evidencias/10_frenazo_aislado_sensor_real.png) |
| **Frenazos ESC3: conducción brusca** | **Simulador:** pulsé "Simular frenazo" 17 s después del anterior, con el supervisor abierto en la web. Se guardó como peligroso, el aviso apareció en el supervisor sin recargar y el mensaje del sistema apareció en el chat. | Cumple | [conductor](evidencias/14_conductor_supervisor_avisado.png), [aviso en el supervisor](evidencias/15_supervisor_aviso_en_vivo.png), [alerta en el chat (9:45 PM)](evidencias/21_chat_supervisor_historial.png) |
| **Frenazos ESC4: frenazos separados** | **Simulador:** pulsé "Simular frenazo" 70 s después del frenazo anterior. Se guardó con `is_dangerous = false`, sin mensaje del sistema ni aviso. En la captura 12 el interruptor aparece en "real" aunque el frenazo se registró como simulado. Repetí la pulsación una vez y el modo simulado se mantuvo (captura 28); no se reprodujo y no sé la causa. | Cumple | [conductor](evidencias/12_frenazos_separados_no_avisa.png), [supervisor sin aviso](evidencias/13_supervisor_sin_aviso.png), [modo que se mantiene](evidencias/28_modo_simulado_se_mantiene.png) |
| **Mapa ESC1: seguimiento** | No interviene el acelerómetro. Concedí el permiso en el emulador y cambié su GPS. Las posiciones se guardaron cada 15 s (21:42:03, :18, :33 y :48) y el marcador del supervisor web se movió sin recargar, con el punto de entrega fijo. | Cumple | [conductor enviando](evidencias/05_conductor_enviando.png), [mapa antes](evidencias/06_mapa_supervisor_antes.png), [mapa después](evidencias/07_mapa_supervisor_despues.png) |
| **Mapa ESC2: permiso denegado** | No interviene el acelerómetro. En una instalación limpia en el emulador pulsé "Don't allow". Apareció la explicación y la app siguió abierta. | Cumple | [diálogo](evidencias/02_permiso_dialogo.png), [mensaje](evidencias/04_permiso_denegado.png) |
| **Llegada ESC1: consulta de la ruta** | No interviene el acelerómetro. Abrí el supervisor en la web: 15 min y 7,1 km. Tras mover el vehículo pulsé "Actualizar": 5 min y 2,7 km. | Cumple | [al abrir](evidencias/06_mapa_supervisor_antes.png), [al actualizar](evidencias/08_eta_actualizada.png) |
| **Llegada ESC2: falla de la API** | No interviene el acelerómetro. Con el supervisor abierto en el emulador, corté el wifi y los datos y pulsé "Actualizar". Apareció "No se pudo calcular el tiempo de llegada" con "Reintentar" y la app siguió abierta. Al restablecer la red y pulsar "Reintentar" volvió la estimación. El escenario escribe "No se puedo"; la app muestra la forma correcta, "pudo". | Cumple | [falla](evidencias/18_eta_falla_reintentar.png), [tras reintentar](evidencias/19_eta_reintentar_ok.png) |
| **Chat ESC1: mensajes en tiempo real** | No interviene el acelerómetro. Abrí el chat en los dos dispositivos: conductor en la web y supervisor en el emulador. Envié un mensaje desde cada uno y el otro lo mostró sin recargar. | Cumple | [conductor, antes de enviar](evidencias/22_chat_web_conductor_abierto.png), [enviado por el conductor](evidencias/24_chat_web_conductor_envia.png), [llega al supervisor](evidencias/23_chat_supervisor_recibe.png), [respuesta del supervisor](evidencias/25_chat_supervisor_envia.png), [llega al conductor](evidencias/26_chat_web_conductor_recibe.png) |
| **Chat ESC2: historial y mensajes del sistema** | No interviene el acelerómetro. Cerré el chat, salí del rol, volví a entrar y lo abrí. Aparecieron los mensajes anteriores en orden de hora. Los del sistema van centrados, en rojo, con icono y la etiqueta "Sistema"; los de personas, en globos a los lados. | Cumple | [historial al reabrir](evidencias/27_chat_historial_al_reabrir.png) |

## Resumen

- **Cumplen:** 12 de 12.
- **Pendiente:** repetir los frenazos con el sensor de un teléfono físico.
