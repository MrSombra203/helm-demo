# Informe académico: despliegues progresivos con Argo Rollouts

## Portada

- Universidad: ______________________________
- Facultad: _________________________________
- Asignatura: _______________________________
- Docente: __________________________________
- Estudiante: ________________________________
- Fecha: ____________________________________

---

## 1. Introducción

Este trabajo implementa despliegues progresivos sobre Kubernetes mediante Helm y Argo Rollouts. El proyecto existente `helm-demo` utiliza una aplicación ASP.NET Core que escucha en el puerto `8080`, expuesta originalmente mediante un Service y Helm.

La solución reemplaza el recurso `Deployment` por `Rollout` y demuestra dos estrategias: Canary y Blue-Green.

## 2. Objetivo general

Implementar y validar despliegues progresivos Canary y Blue-Green para la aplicación `helm-demo`, utilizando Argo Rollouts y un chart Helm configurable.

## 3. Objetivos específicos

- Sustituir el recurso `Deployment` por `Rollout` sin mantener dos controladores para la aplicación.
- Configurar cinco réplicas Canary y incrementos `20/40/60/80/100`.
- Configurar Services activo y preview para Blue-Green.
- Diferenciar visualmente las imágenes locales v1 y v2.
- Instalar y verificar Argo Rollouts.
- Realizar promoción manual, detección de fallos, abort y rollback.

## 4. Herramientas utilizadas

- Windows y PowerShell.
- Docker Desktop.
- Minikube.
- Kubernetes y kubectl.
- Helm.
- Argo Rollouts `v1.10.2`.
- ASP.NET Core.
- GitHub y Git para publicar la configuración.

## 5. Descripción de Argo Rollouts

Argo Rollouts es un controlador que amplía Kubernetes con el recurso `Rollout`. Permite estrategias progresivas, pausas manuales o temporizadas, promoción, abort y rollback. Con un esquema de replicas sin proveedor de tráfico externo, los pasos `setWeight` representan una distribución aproximada de los pods, no una gestión HTTP exacta.

## 6. Diferencias entre Deployment y Rollout

| Característica | Deployment | Rollout |
|---|---|---|
| Estrategias | RollingUpdate/Recreate | Canary y Blue-Green |
| Pausas | No ofrece pausas progresivas | Sí, manuales o temporizadas |
| Promoción | Automática por Kubernetes | Manual o automática según configuración |
| Revisión previa | ReplicaSets, sin promoción visual | Conserva revisiones y permite comparar |
| Abort | Requiere rollback manual | Operación específica `abort` |

## 7. Estrategia Canary

Canary desplaza gradualmente la carga entre una revisión estable y una revisión nueva. El proyecto usa cinco replicas, por lo que cada incremento del 20% representa aproximadamente una replica.

La secuencia configurada es:

1. 20% - pausa manual indefinida.
2. 40% - pausa de 60 segundos por defecto.
3. 60% - pausa de 60 segundos por defecto.
4. 80% - pausa de 60 segundos por defecto.
5. 100% - pausa de 60 segundos por defecto.

## 8. Estrategia Blue-Green

Blue-Green mantiene una versión activa y una preview. La versión active sigue atendiendo usuarios mientras preview recibe la nueva revisión. `autoPromotionEnabled: false` exige promoción manual.

El proyecto configura:

- `previewReplicaCount: 2`.
- `scaleDownDelaySeconds: 30`.
- Service activo `helm-demo-bluegreen-active`.
- Service preview `helm-demo-bluegreen-preview`.

## 9. Configuración del proyecto

El chart utiliza:

- Imagen `helm-demo:v1` para estable.
- Imagen `helm-demo:v2` para nueva.
- Puerto HTTP `8080`.
- Puerto Service `80`.
- Réplicas Canary `5`.
- Requests `100m/128Mi`.
- Limits `500m/256Mi`.
- Sondeos `/health`.

## 10. Archivos modificados

- `helm/helm-demo/values.yaml`: valores comunes y estrategia por defecto.
- `helm/helm-demo/values-canary.yaml`: perfil Canary.
- `helm/helm-demo/values-bluegreen.yaml`: perfil Blue-Green.
- `helm/helm-demo/templates/deployment.yaml`: recurso `Rollout`.
- `helm/helm-demo/templates/service.yaml`: Service principal y servicios preview/activo.
- `helm/helm-demo/templates/ingress.yaml`: backend compatible con ambos perfiles.
- `helm/helm-demo/templates/NOTES.txt`: instrucciones de acceso.
- `README.md`: procedimientos operativos.
- `INFORME-EVIDENCIAS.md`: lista de capturas.

## 11. Instalación de Argo Rollouts

El controlador se instaló en el namespace `argo-rollouts`. El CRD `rollouts.argoproj.io` quedó disponible con `v1alpha1`. El pod `argo-rollouts` quedó `Running` y `1/1`.

El plugin oficial fue descargado como `kubectl-argo-rollouts-windows-amd64`, identificado como versión `v1.10.2`, y registrado en el `PATH` del usuario.

## 12. Validación realizada

### 12.1 Helm

Los perfiles Canary y Blue-Green pasaron `helm lint`.

Los renders verificaron:

- Canary: `kind: Rollout`, cinco replicas y ausencia de `kind: Deployment`.
- Blue-Green: `kind: Rollout`, Service activo y Service preview.

### 12.2 Canary ejecutado

La demostración real verificó:

- v1 estable con cinco pods disponibles.
- actualización a v2 detenida en 20%.
- un ReplicaSet v2 con un pod y uno v1 con cuatro pods.
- promoción manual a 40%, 60%, 80% y 100%.
- estado final `Healthy` con cinco pods v2 y el ReplicaSet v1 escalado.
- HTTP con `helm-demo v2` y `/health` respondiendo `Healthy`.

El comando Helm con `--wait` puede agotar el tiempo mientras el Rollout permanece deliberadamente pausado. Esto no indica fallo del recurso.

### 12.3 Simulación de error

Se inició una actualización con la imagen inexistente `helm-demo:defective-v3`.

Los resultados comprobados fueron:

- pod con `ErrImagePull/ImagePullBackOff`;
- ReplicaSet defectuoso sin replicas listas;
- cinco pods v2 permanecieron disponibles;
- ejecución de `abort`;
- ejecución de `undo`;
- estado final `Healthy`;
- ReplicaSet defectuoso escalado a cero;
- respuesta de la aplicación nuevamente con `helm-demo v2`.

### 12.4 Blue-Green ejecutado

La demostración real verificó:

- v1 activo e inicial.
- creación de preview v2.
- acceso al activo mostrando v1.
- acceso al preview mostrando v2 después de reiniciar el port-forward y comprobar los Endpoints.
- promoción manual a v2.
- activo y preview apuntando a los pods v2.
- revisions anteriores escaladas a cero.
- estado final `Healthy`.

Argo Rollouts modifica los selectores de los Services activo y preview. Helm 4 informó un conflicto de field manager durante la actualización. Se resolvió con `helm upgrade --force-conflicts`, que obliga a Helm a reconciliar el campo sin usar `--force-replace`.

## 13. Evidencias

Las capturas reales deben insertarse siguiendo `INFORME-EVIDENCIAS.md`. El proyecto no contiene imágenes falsas ni evidencia inventada.

## 14. Diferencia entre operar el Rollout

- **Pausa:** conserva el estado actual y puede esperar una duración o intervención.
- **Promoción:** continúa la secuencia progresiva.
- **Abort:** cancela el despliegue activo.
- **Undo:** vuelve a una revisión anterior y registra el estado recuperado.
- **Helm rollback:** restaura los valores y recursos de una revisión Helm, pero debe verificarse también el estado del Rollout.

## 15. Problemas encontrados

1. La primera comprobación de Minikube no tenía clúster iniciado.
2. Helm mostró un conflicto al actualizar Services Blue-Green administrados por Argo Rollouts.
3. Los port-forward antiguos perdieron pods cuando las revisiones fueron reemplazadas.
4. El Canary no representa tráfico HTTP exacto sin un proveedor de routing configurado.
5. El update Canary con `--wait` no termina mientras el primer paso está pausado manualmente.

Las soluciones fueron iniciar Minikube, usar `--force-conflicts`, reiniciar port-forward y validar directamente los pods, Endpoints y el plugin.

## 16. Conclusiones

Argo Rollouts permite detener, revisar y promover revisiones de forma controlada. El Canary mostró incrementos y rollback, mientras Blue-Green separó de forma clara las rutas activo y preview.

El proyecto conserva los nombres, puertos y namespace existentes donde corresponde y demuestra claramente las etiquetas v1/v2.

## 17. Recomendaciones

- Usar Argo Rollouts con un proveedor real de routing para tráfico HTTP exacto.
- Mantener tags Docker v1 y v2 inmutables.
- Habilitar validaciones automatizadas antes de promociones.
- Usar almacenamiento y seguridad reales para producción.
- Publicar los manifiestos y valores Helm en GitOps.
- Definir un presupuesto mínimo de replicas y recursos adecuado al clúster.

## 18. Referencias

- Documentación oficial de Argo Rollouts: https://argoproj.github.io/argo-rollouts/
- Repositorio oficial de Argo Rollouts: https://github.com/argoproj/argo-rollouts
- Documentación de Helm: https://helm.sh/docs/
- Documentación de Kubernetes Deployments, Services y autoscaling.
- Documentación de Minikube: https://minikube.sigs.k8s.io/docs/
