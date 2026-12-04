# Guía de capturas para el informe académico

Las figuras siguientes muestran momentos que deben capturarse directamente del entorno. No sustituyan estas indicaciones con imágenes reconstruidas o editadas.

La carpeta `docs/capturas-argo-rollouts/` contiene las capturas reales disponibles actualmente:

- [Capturas disponibles](docs/capturas-argo-rollouts/README-CAPTURAS.md)
- [Canary v2](docs/capturas-argo-rollouts/14-canary-v2.png)
- [Blue-Green activo v2](docs/capturas-argo-rollouts/16-bluegreen-active-v2.png)
- [Blue-Green preview v2](docs/capturas-argo-rollouts/17-bluegreen-preview-v2.png)

## Figura 1 - Estructura final del proyecto

- **Momento:** después de listar `helm/`, `k8s/` y `src/`.
- **Comando visible:** `Get-ChildItem -Recurse -Depth 3`
- **Resultado esperado:** archivos Helm, plantilla Rollout, valores Canary/Blue-Green y código ASP.NET.
- **Pie sugerido:** «Figura 1. Organización final del proyecto helm-demo».
- **Sección:** Estructura del proyecto.

## Figura 2 - Instalación del controlador

- **Momento:** después de completar la instalación.
- **Comando:** `kubectl get pods -n argo-rollouts`
- **Resultado:** pod `argo-rollouts` en `Running` y `1/1`.
- **Pie:** «Figura 2. Controlador Argo Rollouts instalado».
- **Sección:** Instalación de Argo Rollouts.

## Figura 3 - CRD

- **Momento:** inmediatamente después de consultar el CRD.
- **Comando:** `kubectl get crd rollouts.argoproj.io`
- **Resultado:** CRD con versión `v1alpha1`.
- **Pie:** «Figura 3. Verificación del CRD rollouts.argoproj.io».
- **Sección:** Instalación de Argo Rollouts.

## Figura 4 - Plugin

- **Momento:** después de mostrar la versión del plugin.
- **Comando:** `kubectl argo rollouts version`
- **Resultado:** versión oficial descargada.
- **Pie:** «Figura 4. Plugin oficial kubectl argo rollouts».
- **Sección:** Herramientas utilizadas.

## Figura 5 - Lint Canary

- **Momento:** al finalizar ambos lint.
- **Comando:** `helm lint .\helm\helm-demo -f ...values-canary.yaml`
- **Resultado:** `1 chart(s) linted, 0 chart(s) failed`.
- **Pie:** «Figura 5. Validación lint del perfil Canary».
- **Sección:** Validación de Helm.

## Figura 6 - Render Canary

- **Momento:** después de mostrar los recursos renderizados.
- **Comando:** `helm template helm-demo-canary ... -f values-canary.yaml`
- **Resultado:** `kind: Rollout`, pasos y ausencia de `kind: Deployment`.
- **Pie:** «Figura 6. Render Helm con Rollout Canary».
- **Sección:** Validación de Helm.

## Figura 7 - Render Blue-Green

- **Momento:** después de renderizar el perfil Blue-Green.
- **Comando:** `helm template helm-demo-bluegreen ... -f values-bluegreen.yaml`
- **Resultado:** Rollout, Service activo y preview.
- **Pie:** «Figura 7. Render Helm con servicios activo y preview».
- **Sección:** Validación de Helm.

## Figura 8 - v1 estable en Canary

- **Momento:** antes de iniciar la actualización.
- **Comandos:** `kubectl argo rollouts get rollout` y `kubectl get pods`.
- **Resultado:** estado `Healthy`, cinco réplicas y `helm-demo:v1`.
- **Pie:** «Figura 8. Canary estable con cinco réplicas v1».
- **Sección:** Despliegue Canary.

## Figura 9 - Canary detenido en 20%

- **Momento:** inmediatamente después de iniciar la actualización.
- **Comandos:** `helm upgrade ... image.tag=v2` y `kubectl argo rollouts get rollout`.
- **Resultado:** `Paused`, `SetWeight: 20`, un pod v2 y cuatro pods v1 aproximadamente.
- **Pie:** «Figura 9. Canary detenido manualmente en 20%».
- **Sección:** Procedimiento Canary.

## Figura 10 - Pods v1 y v2

- **Momento:** durante el 20% o una etapa intermedia.
- **Comando:** consulta custom-columns de pods.
- **Resultado:** imágenes `helm-demo:v1` y `helm-demo:v2`.
- **Pie:** «Figura 10. Pods correspondientes a v1 y v2».
- **Sección:** Evidencias de la actualización.

## Figura 11 - Aplicación respondiendo

- **Momento:** durante pruebas HTTP con el Service.
- **Comando:** `curl.exe http://localhost:8083/`
- **Resultado:** página con `helm-demo v1` o `helm-demo v2`.
- **Pie:** «Figura 11. Versión observada desde la aplicación».
- **Sección:** Validación de resultados.

## Figura 12 - Promoción manual

- **Momento:** justo después de ejecutar la promoción.
- **Comando:** `kubectl argo rollouts promote ...`
- **Resultado:** salida `rollout promoted`.
- **Pie:** «Figura 12. Ejecución de la promoción manual».
- **Sección:** Promoción manual.

## Figura 13 - Etapa intermedia

- **Momento:** al observar 40%, 60% u 80%.
- **Comando:** `kubectl argo rollouts get rollout`.
- **Resultado:** pesos y número actualizado de pods.
- **Pie:** «Figura 13. Etapa intermedia del Canary».
- **Sección:** Procedimiento Canary.

## Figura 14 - Canary al 100%

- **Momento:** después de completar la última promoción.
- **Comando:** `kubectl argo rollouts get rollout`.
- **Resultado:** `Healthy`, cinco réplicas v2 y ReplicaSet v1 escalado.
- **Pie:** «Figura 14. Canary completado al 100%».
- **Sección:** Validación Canary.

## Figura 15 - Blue-Green antes de promover

- **Momento:** después de crear el preview v2.
- **Comando:** `kubectl argo rollouts get rollout helm-demo-bluegreen`.
- **Resultado:** v1 activo y v2 preview, estado pausado.
- **Pie:** «Figura 15. Servicios activo y preview».
- **Sección:** Despliegue Blue-Green.

## Figura 16 - Servicio activo v1

- **Momento:** antes de promover Blue-Green.
- **Comando:** `curl.exe http://localhost:8084/`
- **Resultado:** `helm-demo v1`.
- **Pie:** «Figura 16. Servicio activo atendiendo v1».
- **Sección:** Validación Blue-Green.

## Figura 17 - Preview v2

- **Momento:** antes de promover Blue-Green.
- **Comando:** `curl.exe http://localhost:8085/` o puerto alternativo disponible.
- **Resultado:** `helm-demo v2`.
- **Pie:** «Figura 17. Servicio preview atendiendo v2».
- **Sección:** Validación Blue-Green.

## Figura 18 - Promoción Blue-Green

- **Momento:** después de ejecutar la promoción.
- **Comando:** `kubectl argo rollouts promote helm-demo-bluegreen`.
- **Resultado:** v2 como estable y activo.
- **Pie:** «Figura 18. Promoción manual Blue-Green».
- **Sección:** Promoción Blue-Green.

## Figura 19 - Simulación del error

- **Momento:** después de iniciar `defective-v3`.
- **Comandos:** `kubectl argo rollouts get rollout` y `kubectl get pods`.
- **Resultado:** revision defectuosa con `ErrImagePull` o `ImagePullBackOff`.
- **Pie:** «Figura 19. Simulación controlada de una revisión defectuosa».
- **Sección:** Simulación del problema.

## Figura 20 - Abort, undo y recuperación

- **Momento:** después de comprobar el estado final.
- **Comandos:** `abort`, `undo`, `status` y `get rollout`.
- **Resultado:** estado `Healthy`, revisión defectuosa escalada y v2 estable.
- **Pie:** «Figura 20. Recuperación final de la versión estable».
- **Sección:** Procedimiento de rollback.
