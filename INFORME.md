# Informe de despliegue con Kubernetes

**Proyecto:** Helm Demo  
**Repositorio publico:** https://github.com/MrSombra203/helm-demo  
**Rama:** `main`  
**Fecha de ejecucion:** 27 de noviembre de 2026  
**Herramientas verificadas:** Docker Desktop, Minikube, kubectl y Helm

## 1. Objetivo

Configurar un clúster local con Docker/Minikube y desplegar una plataforma distinta a las vistas en clase. Se utilizo **Elasticsearch 8.16.1** mediante un **Deployment** y su **ReplicaSet** administrado internamente. También se preparo un manifiesto didáctico de ReplicaSet puro para comparar ambos conceptos.

## 2. Evidencia del repositorio publico

El repositorio esta publicado como publico y contiene el chart Helm, la aplicación, los manifiestos Kubernetes y la documentación.

![Repositorio público](docs/evidencias/repositorio.png)

Enlaces principales:

- [Repositorio publico](https://github.com/MrSombra203/helm-demo)
- [Manifiesto Deployment y Service](k8s/elasticsearch/deployment.yaml)
- [Manifiesto ReplicaSet puro](k8s/elasticsearch/replicaset-puro.yaml)
- [Instrucciones completas](README.md)
- [Commit actual](https://github.com/MrSombra203/helm-demo/commits/main)

## 3. Configuración aplicada

El Deployment configura:

- Imagen: `docker.io/library/elasticsearch:8.16.1`
- Réplicas: `1`
- Servicio: `ClusterIP`, puerto `9200`
- Estrategia: `RollingUpdate`
- Sondeos: `startupProbe`, `readinessProbe` y `livenessProbe`
- Solicitudes: `250m` CPU y `1Gi` memoria
- Límites: `1` CPU y `2Gi` memoria
- Modo didáctico: `discovery.type=single-node`

El namespace utilizado fue `elasticsearch-demo`.

El ReplicaSet puro tiene tres replicas cuando se escala:

```powershell
kubectl apply -f .\k8s\elasticsearch\replicaset-puro.yaml -n elasticsearch-demo
kubectl scale replicaset elasticsearch-rs-demo -n elasticsearch-demo --replicas=3
```

## 4. Evidencia de despliegue

El API server aceptó la configuración del Deployment y del Service. Minikube mostró el Deployment, su ReplicaSet y el pod en estado listo.

![Estado de Kubernetes](docs/evidencias/kubernetes.png)

La salida verificada fue:

```text
deployment.apps/elasticsearch   1/1   1   1
replicaset.apps/elasticsearch-64d4bcf5b6   1   1   1
pod/elasticsearch-64d4bcf5b6-xb9z6   1/1   Running
service/elasticsearch   ClusterIP   10.104.231.165   9200/TCP
deployment "elasticsearch" successfully rolled out
```

## 5. Exposición y prueba de la plataforma

El Service expuso Elasticsearch dentro del clúster en el puerto `9200`. Se uso `port-forward` para acceder desde la máquina local:

```powershell
kubectl port-forward service/elasticsearch -n elasticsearch-demo 9201:9200
curl.exe "http://localhost:9201/_cluster/health?pretty"
```

Se uso el puerto local `9201` porque `9200` estaba ocupado.

La respuesta devuelta por Elasticsearch fue:

- Versión: `8.16.1`
- Estado del clúster: `green`
- Nodos: `1`
- Porcentaje de shards activos: `100.0`

![Estado verde de Elasticsearch](docs/evidencias/elasticsearch.png)

## 6. Prueba de reconciliación del ReplicaSet

Se elimino el pod administrado por el Deployment:

```powershell
kubectl delete pod elasticsearch-64d4bcf5b6-xb9z6 -n elasticsearch-demo
kubectl rollout status deployment/elasticsearch -n elasticsearch-demo --timeout=600s
```

El ReplicaSet creó automáticamente un nuevo pod. El resultado nuevo fue:

```text
pod/elasticsearch-64d4bcf5b6-xb9z6   1/1   Running
```

Durante la segunda prueba, la API volvió a responder con el mismo estado verde desde el nuevo pod.

## 7. Deployment y ReplicaSet

| Componente | Función |
|---|---|
| Deployment | Declara la imagen, replicas, estrategia y sondeos; crea y administra ReplicaSets |
| ReplicaSet | Garantiza que exista el numero deseado de pods |
| Pod | Ejecuta Elasticsearch |
| Service | Expone los pods listos mediante una dirección estable |
| RollingUpdate | Permite sustituir pods gradualmente al actualizar |

El ReplicaSet puro mantiene replicas, pero no ofrece de forma integrada actualizaciones graduales ni historial de revisiones. Por eso Kubernetes recomienda administrar ReplicaSets mediante un Deployment.

## 8. Usos posibles

- Búsqueda de texto completo.
- Motor de analítica sobre documentos JSON.
- Almacenamiento temporal de índices de prueba.
- Exploración y análisis de logs.
- Observabilidad junto con Kibana y Grafana.
- Base para una arquitectura con Beats, Logstash y OpenSearch.
- Práctica de escalado, reinicio, sondeos y exposición de servicios.

Para un despliegue real se debe usar configuración distribuida, descubrimiento entre nodos, seguridad, certificados, persistencia y almacenamiento externo. Por estas razones, el montaje actual no representa un clúster de producción.

## 9. Despliegue automatizado con Argo CD y GitOps

Se añadió una ruta independiente de GitOps en `k8s/gitops/` para desplegar la aplicación ASP.NET mediante Argo CD.

![Argo CD application](docs/evidencias/argocd.png)

![Recursos GitOps](docs/evidencias/gitops-resources.png)

### 9.1 Recursos configurados

- **Deployment:** dos replicas iniciales, labels `app: helm-demo` y `delivery: gitops`, puerto `8080`, requests de `100m/128Mi` y limits de `500m/256Mi`.
- **Service:** tipo `NodePort`, puerto `80`, `targetPort: http` y puerto de nodo `30080`.
- **HPA:** mínimo `2`, máximo `5` y uso objetivo de CPU del `50%`.
- **Application:** `helm-demo-gitops`, apuntando a `https://github.com/MrSombra203/helm-demo.git`, rama `main`, ruta `k8s/gitops/`.
- **Sincronización:** automática con `prune: true` y `selfHeal: true`.

Los manifiestos se encuentran en:

- [Deployment GitOps](k8s/gitops/deployment.yml)
- [Service NodePort](k8s/gitops/service.yml)
- [Horizontal Pod Autoscaler](k8s/gitops/hpa.yml)
- [Namespace](k8s/gitops/namespace.yml)
- [Application de Argo CD](k8s/gitops/argocd-application.yml)

### 9.2 Evidencia de configuración continua

Metrics Server se habilito en Minikube y pudo consultar el uso de recursos. Argo CD se instaló mediante server-side apply y la aplicación quedó sincronizada desde el commit `c09e61d322790f3c1c7859fdcb1628486766ec0a`.

La aplicación respondió mediante el Service:

```text
Título: helm-demo-gitops
Entorno: GitOps-ArgoCD
Mensaje: Aplicación sincronizada automáticamente por Argo CD
Health: Healthy
```

El estado observado de los recursos fue:

```text
Argo CD: Synced / Healthy
Deployment: 2/2
Pods: 2 Running / 1/1 Ready
Service: NodePort 80:30080/TCP
HPA: 2 min, 5 max, 50% CPU, 2 replicas actuales
Metrics: 35m y 24m CPU por pod
```

Al generar carga, el HPA llegó a mostrar hasta tres replicas. Al bajar la carga, volvió al mínimo de dos. Esta caída es el comportamiento correcto del escalado descendente.
