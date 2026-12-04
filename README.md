# Helm Demo: ASP.NET Core en Kubernetes

Ejemplo mínimo para entender el ciclo de entrega con Docker, Helm y Kubernetes local. La página muestra el nombre y mensaje de la aplicación, la versión, el entorno y el pod que la ejecuta. `/health` responde `Healthy` y se usa en las sondas de Kubernetes.

## Requisitos

- Windows 10/11, Visual Studio Code y PowerShell.
- Git.
- .NET 10 SDK.
- Docker Desktop con el motor Linux activo.
- Minikube, Helm 3 o 4 y kubectl. Minikube puede ejecutar kubectl con `minikube kubectl --`.
- WSL 2 y la característica de Windows Virtual Machine Platform para que Docker Desktop ejecute contenedores Linux.

Comprueba las herramientas en PowerShell:

```powershell
dotnet --version
git --version
docker --version
helm version
minikube version
kubectl version --client
```

En Windows se pueden instalar con WinGet (si no están ya instaladas):

```powershell
winget install -e --id Microsoft.DotNet.SDK.10
winget install -e --id Docker.DockerDesktop
winget install -e --id Kubernetes.minikube
winget install -e --id Helm.Helm
winget install -e --id Kubernetes.kubectl
winget install -e --id Git.Git
winget install -e --id Microsoft.VisualStudioCode
```

Si Minikube no queda disponible despues de instalarlo con WinGet, descarga el ejecutable oficial a una carpeta del usuario y agregala al `PATH`:

```powershell
New-Item -ItemType Directory -Force "$HOME\.local\bin" | Out-Null
curl.exe --fail --location --show-error `
  https://storage.googleapis.com/minikube/releases/latest/minikube-windows-amd64.exe `
  --output "$HOME\.local\bin\minikube.exe"
$env:PATH = "$HOME\.local\bin;$env:PATH"
minikube version
```

### Preparar WSL 2 y Docker Desktop en Windows

Abre PowerShell **como administrador** y habilita las características necesarias:

```powershell
Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Windows-Subsystem-Linux -All -NoRestart
Enable-WindowsOptionalFeature -Online -FeatureName VirtualMachinePlatform -All -NoRestart
Restart-Computer
```

Después del reinicio, abre PowerShell normal y ejecuta:

```powershell
wsl --update
wsl --set-default-version 2
wsl --status
```

Abre Docker Desktop, selecciona el motor Linux basado en WSL 2 y espera a que indique que está en ejecución. Verifica con `docker info`. Reinicia la terminal después de instalar herramientas; confirma que `helm`, `kubectl` y `minikube` estén en `PATH`.

## Arquitectura

```text
Navegador -- port-forward (o Ingress opcional) --> Service :80
                                                   |
                                       Deployment --> Pods :8080
                                                   |
                            ConfigMap + Downward API (nombre del pod)
```

Helm renderiza el Deployment, Service, ConfigMap y, opcionalmente, Ingress a partir de `helm/helm-demo/values.yaml`. El Service selecciona los pods mediante los mismos labels que usa el selector del Deployment. La aplicación escucha en el puerto 8080 del contenedor; el Service publica el puerto 80. La sonda de vida y la de disponibilidad consultan `/health`.

## Estructura

```text
.
├── src/HelmDemoApp/          # Aplicación ASP.NET Core
├── helm/helm-demo/
│   ├── Chart.yaml
│   ├── values.yaml
│   └── templates/            # Deployment, Service, ConfigMap, Ingress y helpers
├── k8s/elasticsearch/        # Ejercicios de Deployment y ReplicaSet
├── Dockerfile                # Compilación multietapa
├── .dockerignore
└── README.md
```

## Ejecutar sin contenedores

Desde la raíz del proyecto:

```powershell
$env:APP_NAME = "helm-demo"
$env:APP_VERSION = "1.0.0"
$env:APP_ENVIRONMENT = "Local"
$env:APP_MESSAGE = "Aplicación desplegada correctamente con Helm"
dotnet run --project .\src\HelmDemoApp\HelmDemoApp.csproj -- --urls http://localhost:8080
```

Abre `http://localhost:8080` y `http://localhost:8080/health`. Para detener la aplicación, pulsa Ctrl+C. Verifica la compilación por separado con:

```powershell
dotnet build .\src\HelmDemoApp\HelmDemoApp.csproj --configuration Release
```

## Construir y probar la imagen Docker

Desde la raíz, con Docker Desktop en ejecución:

```powershell
docker build -t helm-demo:1.0.0 .
docker run --rm -d --name helm-demo-local -p 8080:8080 `
  -e APP_NAME=helm-demo `
  -e APP_VERSION=1.0.0 `
  -e APP_ENVIRONMENT=Local `
  -e "APP_MESSAGE=Aplicación desplegada correctamente con Helm" `
  helm-demo:1.0.0
curl.exe http://localhost:8080/
curl.exe http://localhost:8080/health
docker stop helm-demo-local
```

La respuesta de salud debe ser `Healthy`; la página debe mostrar los valores indicados y `ejecución-local` como pod, ya que el contenedor local no recibe la Downward API.

## Iniciar Minikube

```powershell
minikube start --driver=docker
minikube status
kubectl cluster-info
```

Si prefieres usar el kubectl integrado de Minikube, sustituye `kubectl` por `minikube kubectl --` en los comandos siguientes. Para usar Ingress, activa también el controlador de Minikube:

```powershell
minikube addons enable ingress
```

## Cargar la imagen local

Construye la imagen en Docker y cárgala en Minikube. Esto evita publicar la imagen en un registro:

```powershell
docker build -t helm-demo:1.0.0 .
minikube image load helm-demo:1.0.0
minikube image ls | Select-String helm-demo
```

El chart usa `imagePullPolicy: IfNotPresent`, por lo que Kubernetes puede ejecutar la imagen cargada localmente.

## Ejercicio Elasticsearch: Deployment y ReplicaSet

Este ejercicio usa Elasticsearch como ejemplo de búsqueda de texto completo, analítica y exploración de logs. Un Deployment declara el estado deseado y crea/gestiona un ReplicaSet; el ReplicaSet mantiene el número de pods indicado. El Service del Deployment solo selecciona sus propios pods, no los del ReplicaSet independiente.

El Deployment deja una réplica porque `discovery.type=single-node` inicia un nodo independiente: aumentar las réplicas no convierte esos pods en un clúster ni comparte sus datos. Es una demostración efímera, sin almacenamiento persistente y con seguridad desactivada; no usar así en producción. Para un clúster Elasticsearch real, configurar descubrimiento, seguridad y almacenamiento persistente, normalmente con StatefulSet.

Crea un namespace y aplica el Deployment y su Service:

```powershell
kubectl create namespace elasticsearch-demo
kubectl apply -n elasticsearch-demo -f .\k8s\elasticsearch\deployment.yaml
kubectl rollout status deployment/elasticsearch -n elasticsearch-demo --timeout=600s
kubectl get deployments,replicasets,pods,services -n elasticsearch-demo
```

La salida debe mostrar un Deployment listo (`1/1`), un ReplicaSet creado por el Deployment y un pod `Running`/`Ready`. Comprueba la API a través del Service:

```powershell
kubectl port-forward service/elasticsearch -n elasticsearch-demo 9200:9200
```

Si el puerto local `9200` está ocupado, usa `9201:9200` y consulta `http://localhost:9201/`.

En otra terminal:

```powershell
curl.exe http://localhost:9200/
curl.exe "http://localhost:9200/_cluster/health?pretty"
```

Para observar la reconciliación, elimina el pod del Deployment y comprueba que el ReplicaSet lo repone:

```powershell
kubectl delete pod -n elasticsearch-demo -l app=elasticsearch,component=deployment
kubectl get pods -n elasticsearch-demo -w
```

Pulsa Ctrl+C al ver el nuevo pod listo. El Deployment sirve para gestionar despliegues, actualizaciones graduales y rollback de aplicaciones; sus ReplicaSets conservan el número deseado de pods. El manifiesto de Deployment también define una política `RollingUpdate`.

Para contrastarlo, elimina el ejercicio anterior y aplica el ReplicaSet independiente:

```powershell
kubectl delete -f .\k8s\elasticsearch\deployment.yaml -n elasticsearch-demo
kubectl apply -f .\k8s\elasticsearch\replicaset-puro.yaml -n elasticsearch-demo
kubectl scale replicaset elasticsearch-rs-demo -n elasticsearch-demo --replicas=3
kubectl get replicaset,pods -n elasticsearch-demo
```

Este ReplicaSet mantiene tres pods, pero no ofrece actualizaciones graduales ni rollback por sí solo; en aplicaciones se recomienda gestionar ReplicaSets mediante Deployments. Los pods de este ejercicio son también nodos Elasticsearch independientes, no una base de datos replicada. Limpia al terminar:

```powershell
kubectl delete namespace elasticsearch-demo
```

## Instalar con Helm (versión 1.0.0)

Desde la raíz del proyecto, valida y renderiza el chart antes de instalarlo:

```powershell
helm lint .\helm\helm-demo
helm template helm-demo .\helm\helm-demo
```

La salida debe incluir un Deployment con dos réplicas, un Service en el puerto 80, un ConfigMap y no debe incluir Ingress (está deshabilitado por defecto). Instala la release:

```powershell
helm upgrade --install helm-demo .\helm\helm-demo `
  --namespace helm-demo `
  --create-namespace `
  --wait
```

Comprueba el estado:

```powershell
helm status helm-demo --namespace helm-demo
kubectl get deployments,pods,services,configmaps -n helm-demo
kubectl get pods -n helm-demo -o wide
```

Accede a la aplicación con port-forward:

```powershell
kubectl port-forward service/helm-demo -n helm-demo 8080:80
```

Mientras el comando siga en primer plano, abre otra terminal y consulta `http://localhost:8080/` y `http://localhost:8080/health`.

### Ingress opcional

El controlador puede tardar un poco en estar listo tras habilitar el addon. Instala (o actualiza) con Ingress habilitado:

```powershell
helm upgrade --install helm-demo .\helm\helm-demo `
  --namespace helm-demo `
  --set ingress.enabled=true `
  --set ingress.host=helm-demo.local `
  --wait
kubectl get ingress -n helm-demo
```

Obtén la IP de Minikube y prueba el host sin cambiar el archivo `hosts`:

```powershell
$minikubeIp = minikube ip
curl.exe -H "Host: helm-demo.local" "http://$minikubeIp/"
```

También puedes añadir `"$minikubeIp helm-demo.local"` a `C:\Windows\System32\drivers\etc\hosts` desde una terminal elevada y abrir `http://helm-demo.local`. Si Ingress no responde, verifica que `minikube addons enable ingress` terminó y que los pods del controlador están listos con `kubectl get pods -n ingress-nginx`.

## Actualización, historial y rollback

Para que la revisión 2 use una imagen disponible en Minikube, constrúyela y cárgala primero:

```powershell
docker build -t helm-demo:2.0.0 .
minikube image load helm-demo:2.0.0
```

Actualiza a la versión 2.0.0, cambia el mensaje y aumenta las réplicas a tres:

```powershell
helm upgrade helm-demo .\helm\helm-demo `
  --namespace helm-demo `
  --set-string image.tag=2.0.0 `
  --set-string app.version=2.0.0 `
  --set-string 'app.message=Aplicación actualizada a la versión 2.0.0 con Helm' `
  --set replicaCount=3 `
  --description "Actualizando la aplicacion a 2.0.0" `
  --wait
```

Entra a la página para ver el nuevo mensaje, versión y número de pods. Consulta las revisiones:

```powershell
helm history helm-demo --namespace helm-demo
```

La revisión 1 es la instalación 1.0.0 y la revisión 2 es la actualización. La columna `APP VERSION` de `helm history` muestra el `appVersion` fijo del chart (`Chart.yaml`); la versión visible de la página procede de `app.version` en `values.yaml`. Para volver a la revisión anterior:

```powershell
helm rollback helm-demo 1 --namespace helm-demo --wait
helm history helm-demo --namespace helm-demo
kubectl get deployments,pods -n helm-demo
```

El rollback crea una nueva revisión (normalmente la 3), pero restaura la configuración de la revisión 1: versión y mensaje 1.0.0 y dos réplicas. Compruébalo en la página, manteniendo el port-forward activo.

## Diagnóstico

```powershell
kubectl get all -n helm-demo
kubectl describe deployment helm-demo -n helm-demo
kubectl describe pods -n helm-demo
kubectl logs deployment/helm-demo -n helm-demo
kubectl get events -n helm-demo --sort-by=.metadata.creationTimestamp
helm status helm-demo -n helm-demo
helm get values helm-demo -n helm-demo
helm lint .\helm\helm-demo
helm template helm-demo .\helm\helm-demo
```

Para validar el chart con Ingress habilitado sin instalarlo:

```powershell
helm template helm-demo .\helm\helm-demo --set ingress.enabled=true
```

## Argo CD y GitOps

Los manifiestos independientes de GitOps se encuentran en `k8s/gitops/`:

- `deployment.yml`: Deployment con dos replicas, recursos de CPU/memoria y sondas.
- `service.yml`: Service `NodePort` en el puerto `30080`.
- `hpa.yml`: escalado entre dos y cinco replicas con objetivo de CPU del 50%.
- `namespace.yml`: namespace `gitops-demo`.
- `argocd-application.yml`: Application de Argo CD con sincronización automática.

Construye y carga la imagen usada por el Deployment:

```powershell
docker build -t helm-demo:1.0.0 .
minikube image load helm-demo:1.0.0
```

Habilita Metrics Server y espera a que esté disponible:

```powershell
minikube addons enable metrics-server
kubectl wait -n kube-system deployment/metrics-server `
  --for=condition=Available --timeout=180s
kubectl top nodes
```

Instala Argo CD en el clúster:

```powershell
kubectl create namespace argocd
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl wait -n argocd deployment/argocd-server `
  --for=condition=Available --timeout=300s
```

Valida y aplica los recursos base antes de registrar la aplicación:

```powershell
kubectl apply -f .\k8s\gitops\namespace.yml
kubectl apply --dry-run=server -f .\k8s\gitops\deployment.yml
kubectl apply --dry-run=server -f .\k8s\gitops\service.yml
kubectl apply --dry-run=server -f .\k8s\gitops\hpa.yml
kubectl apply -f .\k8s\gitops\argocd-application.yml
```

El manifiesto `argocd-application.yml` apunta al repositorio público `https://github.com/MrSombra203/helm-demo.git`, usa la rama `main`, observa `k8s/gitops/` y habilita `automated`, `prune` y `selfHeal`.

Comprueba la aplicación y los recursos:

```powershell
kubectl get applications -n argocd
kubectl get deployments,pods,services,hpa -n gitops-demo
kubectl describe hpa helm-demo -n gitops-demo
kubectl get hpa helm-demo -n gitops-demo --watch
```

Expón la aplicación por NodePort:

```powershell
$ip = minikube ip
curl.exe "http://$ip:30080/"
curl.exe "http://$ip:30080/health"
```

Para probar el aumento de replicas puedes generar carga contra el Service. Observa el HPA en una terminal y el flujo de solicitudes en otra:

```powershell
# Terminal 1
kubectl get hpa helm-demo -n gitops-demo --watch

# Terminal 2
$ip = minikube ip
while ($true) { curl.exe -s "http://$ip:30080/health" | Out-Null }
```

El HPA debe mantener inicialmente dos replicas y puede aumentarlas hasta cinco cuando el uso medio de CPU supera el objetivo del 50%. Al reducir la carga, el número descenderá hasta el mínimo después de estabilizarse.

Obtén la contraseña inicial de Argo CD y abre su interfaz:

```powershell
$password = kubectl -n argocd get secret argocd-initial-admin-secret `
  -o jsonpath="{.data.password}" |
  ForEach-Object { [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($_)) }
$password
kubectl port-forward service/argocd-server -n argocd 8081:443
```

Abre `https://localhost:8081` y entra como `admin` con la contraseña obtenida. Acepta el certificado local de desarrollo si el navegador lo solicita.

Para demostrar GitOps, modifica `APP_MESSAGE` o `replicas` en `k8s/gitops/deployment.yml`, sube el cambio a GitHub y espera a que Argo CD muestre `Synced` y `Healthy`. La sincronización automática aplica el cambio y elimina recursos retirados gracias a `prune`; `selfHeal` revierte cambios manuales fuera de Git.

## Argo Rollouts: Canary y Blue-Green

El chart reemplaza el recurso `Deployment` por un `Rollout` de Argo Rollouts. La estrategia se selecciona desde `rollout.strategy`:

- `canary`: cinco réplicas, pesos `20/40/60/80/100`, primera pausa manual y pausas posteriores configurables.
- `blueGreen`: Service activo y preview, promoción manual y `scaleDownDelaySeconds` configurable.

Archivos nuevos de valores:

- `helm/helm-demo/values-canary.yaml`
- `helm/helm-demo/values-bluegreen.yaml`

### Instalar Argo Rollouts

```powershell
kubectl create namespace argo-rollouts
curl.exe --fail --location --show-error `
  https://github.com/argoproj/argo-rollouts/releases/latest/download/install.yaml |
  kubectl apply --server-side --force-conflicts -n argo-rollouts -f -

kubectl wait -n argo-rollouts deployment/argo-rollouts `
  --for=condition=Available --timeout=300s
kubectl get crd rollouts.argoproj.io
kubectl get pods -n argo-rollouts
```

Instala el plugin oficial para Windows:

```powershell
New-Item -ItemType Directory -Force "$HOME\.local\bin" | Out-Null
curl.exe --fail --location --show-error `
  https://github.com/argoproj/argo-rollouts/releases/download/v1.10.2/kubectl-argo-rollouts-windows-amd64 `
  --output "$HOME\.local\bin\kubectl-argo-rollouts.exe"

$env:PATH="$HOME\.local\bin;$env:PATH"
kubectl argo rollouts version
```

### Crear las imágenes v1 y v2

Las imágenes locales deben cargarse en Minikube y deben tener tags verificables:

```powershell
docker tag helm-demo:1.0.0 helm-demo:v1
docker tag helm-demo:2.0.0 helm-demo:v2
minikube image load helm-demo:v1
minikube image load helm-demo:v2
minikube image ls | Select-String 'helm-demo:(v1|v2)'
```

La aplicación muestra `helm-demo v1` o `helm-demo v2` mediante `APP_NAME` y `APP_VERSION`.

### Validación de Helm

```powershell
helm lint .\helm\helm-demo -f .\helm\helm-demo\values-canary.yaml
helm lint .\helm\helm-demo -f .\helm\helm-demo\values-bluegreen.yaml

helm template helm-demo-canary .\helm\helm-demo `
  -n helm-demo -f .\helm\helm-demo\values-canary.yaml

helm template helm-demo-bluegreen .\helm\helm-demo `
  -n helm-demo -f .\helm\helm-demo\values-bluegreen.yaml
```

El render de Canary debe contener `kind: Rollout` y no `kind: Deployment`. El render de Blue-Green debe contener dos Services y el Rollout con `activeService`, `previewService` y `autoPromotionEnabled: false`.

Sin gestión de tráfico externa, `setWeight` distribuye los pods de forma aproximada según el número total de réplicas. Este proyecto no contiene Istio ni NGINX Traffic Routing.

### Demostración Canary

Instala v1:

```powershell
kubectl create namespace helm-demo
helm upgrade --install helm-demo-canary .\helm\helm-demo `
  -n helm-demo -f .\helm\helm-demo\values-canary.yaml `
  --set-string image.tag=v1 `
  --set-string app.name='helm-demo v1' `
  --set-string app.version=v1 `
  --set-string app.message='Versión estable v1' `
  --wait --timeout=600s

kubectl argo rollouts status helm-demo-canary -n helm-demo --timeout 180s
kubectl argo rollouts get rollout helm-demo-canary -n helm-demo
kubectl get rollout,replicaset,pods,service -n helm-demo
kubectl argo rollouts dashboard
```

Expón y verifica v1:

```powershell
kubectl port-forward service/helm-demo-canary -n helm-demo 8083:80
curl.exe http://localhost:8083/
curl.exe http://localhost:8083/health
```

Actualiza a v2:

```powershell
helm upgrade helm-demo-canary .\helm\helm-demo `
  -n helm-demo -f .\helm\helm-demo\values-canary.yaml `
  --set-string image.tag=v2 `
  --set-string app.name='helm-demo v2' `
  --set-string app.version=v2 `
  --set-string app.message='Nueva versión v2' `
  --force-conflicts
```

Con Helm 4 usa `--force-conflicts` en las actualizaciones de Rollouts después de operar con el plugin. El plugin puede adquirir la propiedad del campo `POD_NAME.valueFrom.fieldRef`; Helm 4 falla si intenta actualizar ese campo sin forzar la resolución del conflicto. Esta opción reasigna la propiedad del campo al manifiesto de Helm y no recrea los Pods.

El primer paso debe quedar detenido en `20%` con un pod v2 y cuatro pods v1 aproximadamente:

```powershell
kubectl argo rollouts get rollout helm-demo-canary -n helm-demo
kubectl get pods -n helm-demo `
  -l app.kubernetes.io/instance=helm-demo-canary `
  -o custom-columns=NAME:.metadata.name,IMAGE:.spec.containers[0].image,READY:.status.containerStatuses[0].ready
```

Promueve manualmente cada etapa:

```powershell
kubectl argo rollouts promote helm-demo-canary -n helm-demo
kubectl argo rollouts get rollout helm-demo-canary -n helm-demo

# Repite la promoción para 60%, 80% y 100%
kubectl argo rollouts promote helm-demo-canary -n helm-demo
kubectl argo rollouts promote helm-demo-canary -n helm-demo
kubectl argo rollouts promote helm-demo-canary -n helm-demo
kubectl argo rollouts status helm-demo-canary -n helm-demo --timeout 180s
```

Al terminar, v2 debe aparecer como imagen estable y las cinco réplicas deben estar listas.

### Simulación de error y rollback Canary

Inicia una etiqueta inexistente para simular una versión defectuosa:

```powershell
helm upgrade helm-demo-canary .\helm\helm-demo `
  -n helm-demo -f .\helm\helm-demo\values-canary.yaml `
  --set-string image.tag=defective-v3 `
  --set-string app.name='helm-demo defective v3' `
  --set-string app.version=defective-v3 `
  --force-conflicts

kubectl argo rollouts get rollout helm-demo-canary -n helm-demo
kubectl get pods -n helm-demo `
  -l app.kubernetes.io/instance=helm-demo-canary
kubectl describe pod -n helm-demo -l app.kubernetes.io/instance=helm-demo-canary
kubectl logs -n helm-demo -l app.kubernetes.io/instance=helm-demo-canary
```

El pod defectuoso debe aparecer como `ImagePullBackOff` o `ErrImagePull`. Para detenerlo:

```powershell
kubectl argo rollouts abort helm-demo-canary -n helm-demo
kubectl argo rollouts undo helm-demo-canary -n helm-demo
kubectl argo rollouts status helm-demo-canary -n helm-demo --timeout 180s
kubectl argo rollouts get rollout helm-demo-canary -n helm-demo
kubectl get replicasets,pods -n helm-demo `
  -l app.kubernetes.io/instance=helm-demo-canary
```

El resultado estable debe volver a `helm-demo:v2`.

- **Pausar:** detiene temporalmente la secuencia.
- **Promover:** continúa al siguiente paso o completa una pausa.
- **Abortar:** cancela la revisión activa.
- **Undo/rollback:** restaura una revisión anterior y crea una nueva revisión de estado estable.

### Demostración Blue-Green

Instala v1 activo:

```powershell
helm upgrade --install helm-demo-bluegreen .\helm\helm-demo `
  -n helm-demo -f .\helm\helm-demo\values-bluegreen.yaml `
  --set-string image.tag=v1 `
  --set-string app.name='helm-demo v1' `
  --set-string app.version=v1 `
  --wait --timeout=600s
```

Expón activo y preview:

```powershell
kubectl port-forward service/helm-demo-bluegreen-active -n helm-demo 8084:80
kubectl port-forward service/helm-demo-bluegreen-preview -n helm-demo 8085:80

curl.exe http://localhost:8084/
curl.exe http://localhost:8085/
```

Actualiza el preview a v2:

```powershell
helm upgrade helm-demo-bluegreen .\helm\helm-demo `
  -n helm-demo -f .\helm\helm-demo\values-bluegreen.yaml `
  --set-string image.tag=v2 `
  --set-string app.name='helm-demo v2' `
  --set-string app.version=v2 `
  --force-conflicts
```

`--force-conflicts` resuelve los conflictos de ownership que produce Helm 4 cuando el plugin de Argo Rollouts administra campos del Rollout o Argo Rollouts modifica los selectores de los Services activo y preview. No elimina ni recrea los pods como lo haría `--force-replace`.

Verifica ambos servicios y promueve:

```powershell
kubectl argo rollouts get rollout helm-demo-bluegreen -n helm-demo
kubectl get endpoints helm-demo-bluegreen-active helm-demo-bluegreen-preview -n helm-demo

curl.exe http://localhost:8084/
curl.exe http://localhost:8085/

kubectl argo rollouts promote helm-demo-bluegreen -n helm-demo
kubectl argo rollouts status helm-demo-bluegreen -n helm-demo --timeout 180s
kubectl argo rollouts get rollout helm-demo-bluegreen -n helm-demo
```

Después de la promoción, activo y preview deben apuntar a v2. Las réplicas anteriores se reducen después de `scaleDownDelaySeconds: 30`.

Si preview falla:

```powershell
kubectl argo rollouts abort helm-demo-bluegreen -n helm-demo
kubectl argo rollouts get rollout helm-demo-bluegreen -n helm-demo
```

El aborto conserva v1 activo y elimina o escala el preview según el estado del Rollout.

## Eliminar los recursos

```powershell
helm uninstall helm-demo --namespace helm-demo
kubectl delete namespace helm-demo
```

La segunda orden elimina también el namespace creado para la demostración. Si quieres conservarlo, omítela.

## Git y flujo de entrega

Git guarda el historial del código y los cambios de configuración. Inicializa el repositorio local y registra la versión inicial antes de experimentar:

```powershell
git init
git add .
git commit -m "Crear ejemplo de despliegue con Helm"
```

El flujo es: Git versiona el código y el chart; Docker compila y empaqueta la aplicación; Minikube ejecuta Kubernetes local; Helm instala y actualiza los recursos, conserva el historial de releases y permite hacer rollback.

## Errores comunes

- **`dotnet` no se reconoce:** instala el SDK .NET 10 y abre una terminal nueva; valida con `dotnet --version`.
- **Docker no conecta con el daemon:** inicia Docker Desktop y espera a que el motor Linux esté listo; valida con `docker info`.
- **Minikube no inicia:** confirma Docker Desktop activo y vuelve a ejecutar `minikube start --driver=docker`; consulta `minikube status`.
- **`ImagePullBackOff`:** asegúrate de cargar exactamente el tag indicado en Helm (`minikube image load helm-demo:1.0.0`) y de usar `IfNotPresent`.
- **Pod no listo o reinicios:** inspecciona `kubectl describe pod` y `kubectl logs`; confirma el puerto 8080 y que `/health` responde.
- **Helm no encuentra el chart:** ejecuta los comandos desde la raíz y usa la ruta `.\helm\helm-demo`.
- **El servicio no responde:** espera a que `kubectl get pods -n helm-demo` muestre `Running` y `READY 1/1`; revisa el Service y deja activo `kubectl port-forward`.
- **Ingress sin respuesta:** activa el addon `minikube addons enable ingress`, espera al controlador y comprueba la IP y el host.
- **Puerto local ocupado:** cambia el puerto local del port-forward, por ejemplo `8081:80`, y abre `http://localhost:8081`.
