# Capturas reales de Argo Rollouts

Las imágenes de esta carpeta muestran la aplicación respondiendo desde el entorno real de Minikube.

## Capturas disponibles

### Figura 14 - Canary estable al 100%

![Canary v2](14-canary-v2.png)

- **Resultado real:** la aplicación muestra `helm-demo v2`, entorno `Canary` y el pod canario activo.
- **Momento:** después de completar la promoción Canary al 100%.
- **Sección sugerida:** validación Canary.

### Figura 16 - Blue-Green activo

![Blue-Green activo v2](16-bluegreen-active-v2.png)

- **Resultado real:** el Service activo muestra `helm-demo v2` después de la promoción.
- **Momento:** después de `kubectl argo rollouts promote helm-demo-bluegreen`.
- **Sección sugerida:** validación Blue-Green.

### Figura 17 - Blue-Green preview

![Blue-Green preview v2](17-bluegreen-preview-v2.png)

- **Resultado real:** el Service preview muestra `helm-demo v2`.
- **Momento:** después de promocionar v2.
- **Sección sugerida:** validación Blue-Green.

## Capturas pendientes que deben tomarse manualmente

Las siguientes figuras describen estados temporales que ya transcurrieron y no deben reconstruirse con imágenes falsas:

1. Estructura final del proyecto.
2. Instalación del controlador Argo Rollouts.
3. Verificación del CRD.
4. Versión del plugin.
5. Resultado del lint Canary y Blue-Green.
6. Render Canary sin Deployment.
7. Render Blue-Green con activo y preview.
8. v1 estable antes del Canary.
9. Canary detenido en 20%.
10. Pods y ReplicaSets v1/v2.
11. Promoción manual al 40/60/80/100%.
12. Canary al 100%.
13. Blue-Green antes de promocionar.
14. v1 activo y v2 preview.
15. Simulación `defective-v3`.
16. Estado `ErrImagePull/ImagePullBackOff`.
17. Ejecución de `abort`.
18. Ejecución de `undo`.
19. Recuperación final con v2.
20. Estado final saludable.

Para generar las figuras temporales sin inventar resultados, vuelve a ejecutar cada demostración y toma la captura en el instante indicado por `INFORME-EVIDENCIAS.md`.
