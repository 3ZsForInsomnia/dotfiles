# Load FZF helpers for preview functions
if [[ -f "$ZSH_CONFIG_DIR/tools/fzf-helpers.zsh" ]]; then
  source "$ZSH_CONFIG_DIR/tools/fzf-helpers.zsh"
fi

alias k="kubectl"
alias kpf="k port-forward"

# Basic Service/Env/Namespace functions

function resolve_namespace() {
  local service=$1
  local env=$2

  if [[ -n "$service" && -n "$env" ]]; then
    get_namespace_for "$service" "$env"
    return
  fi

  local namespace=${1:-$(kubectl config view --minify -o jsonpath='{..namespace}')}

  if [[ -z "$namespace" ]]; then
    namespace=$(kubectl get namespace -o custom-columns=NAME:.metadata.name --no-headers |
      fzf --height=40% --border --prompt="Select Namespace: ")
  fi

  if [[ -z "$namespace" ]]; then
    echo "No namespace selected." >&2
    return 1
  fi

  echo "$namespace"
}

function get_pods_by_namespace {
  local service=$1
  local env=$2

  local namespace=$(get_namespace_for "$service" "$env")

  # Get the list of pod names in the namespace
  kubectl get pods -n "$namespace" -o custom-columns=NAME:.metadata.name --no-headers 2>/dev/null
}

alias get_pods="k get po -n "

# Function to get the most recent pod based on version
function get_latest_pod {
  local service=$1
  local env=$2

  local namespace=$(get_namespace_for "$service" "$env")

  # Get all matching pods
  local pods=$(get_pods_by_namespace "$service" "$env")

  if [[ -z "$pods" ]]; then
      echo "No pods found in namespace '${namespace}'"
      return 1
  fi

  # Sort by version and get the latest pod
  local latest_pod=$(echo "$pods" | awk -F '-' '{print $3, $0}' | sort -t. -k1,1nr -k2,2nr -k3,3nr | head -n 1 | cut -d' ' -f2)

  # Remove any `<stdin>` from output if present
  local clean_pod=$(echo "$latest_pod" | sed 's/^<stdin>:.*://g')

  echo "$clean_pod"
}

alias view_kpod_logs='kplogs'

function view_kpod_log_latest() {
  local service="$1"
  local env="$2"

  local namespace=$(get_namespace_for "$service" "$env")
  echo "Fetching logs for the latest pod in namespace: $namespace"

  local output=$(get_pods_by_namespace "$service" "$env")
  local pods=("${(@f)$(echo "$output")}")

  local latest_pod=$(get_latest_version_row "${pods[@]}")

  k logs -n "$namespace" "$latest_pod"
}

# Deployment Management

function getKDepls() {
  local service=$1
  local env=$2

  local namespace=$(get_namespace_for "$service" "$env")

  k get deployments -n "$namespace"
}

function delKDepl() {
  local service=$1
  local env=$2
  local deployment=$3

  local namespace=$(get_namespace_for "$service" "$env")

  if [[ -z "$deployment" ]]; then
    deployment=$(fkd "$namespace")
    if [[ -z "$deployment" ]]; then
      return 1
    fi
  fi

  echo "You are about to delete deployment: $deployment in namespace $namespace"
  echo -n "Are you sure? (y/N) "
  read confirm

  if [[ "$confirm" == "y" || "$confirm" == "Y" ]]; then
    k delete deployment "$deployment" -n "$namespace"
    echo "Deployment $deployment deleted"
  else
    echo "Operation canceled"
  fi
}

function findAndDelKDepl() {
  local service=$1
  local env=$2

  local namespace=$(get_namespace_for "$service" "$env")
  local selected_deployment=$(fkd "$namespace")

  if [[ -n "$selected_deployment" ]]; then
    echo "Deleting deployment: $selected_deployment"
    delKDepl "$service" "$env" "$selected_deployment"
  else
    echo "No deployment selected."
    return 1
  fi
}

function getKPodStatus() {
  local service=$1
  local env=$2
  local pod=$3

  local namespace=$(get_namespace_for "$service" "$env")

  if [[ -z "$pod" ]]; then
    echo "🔍 Select pod for logs:"
    pod=$(fkp "$namespace")
    if [[ -z "$pod" ]]; then
      return 1
    fi
  fi

  k get po -n "$namespace" | grep "$pod"
  k describe pod "$pod" -n "$namespace" | grep -A 5 "Conditions:"
}

function restartKPod() {
  local service=$1
  local env=$2
  local pod=$3

  local namespace=$(get_namespace_for "$service" "$env")

  if [[ -z "$pod" ]]; then
    pod=$(fkp "$namespace")
    if [[ -z "$pod" ]]; then
      return 1
    fi
  fi

  echo "This will delete the pod and let Kubernetes recreate it"
  echo -n "Continue with pod $pod? (y/N) "
  read confirm

  if [[ "$confirm" == "y" || "$confirm" == "Y" ]]; then
    kubectl delete pod "$pod" -n "$namespace"
    echo "Pod $pod deleted, waiting for recreation..."
    sleep 2
    kubectl get pod -n "$namespace" | grep $(echo "$pod" | cut -d'-' -f1-2)
  else
    echo "Operation canceled"
  fi
}

# Namespace/Context Management

function kns() {
  # Switch to namespace (service/env aware)
  local service=$1
  local env=$2

  if [[ -n "$service" && -n "$env" ]]; then
    local namespace=$(get_namespace_for "$service" "$env")
    kubectl config set-context --current --namespace="$namespace"
    echo "✅ Switched to namespace: $namespace (service: $service, env: $env)"
  else
    local ns=$(kubectl get namespace -o custom-columns=NAME:.metadata.name --no-headers | fzf --height=40% --border --prompt="Switch to Namespace: ")
    if [[ -n "$ns" ]]; then
      kubectl config set-context --current --namespace="$ns"
      echo "✅ Switched to namespace: $ns"
    else
      echo "No namespace selected."
    fi
  fi
}

# Service/Pod Shell Access

function kinto() {
  if [[ "$1" == "-h" || -z "$1" ]]; then
    echo "Usage: kinto <pod> [namespace] [container]"
    echo "Shell into a kubernetes pod (tries zsh, then bash, then sh)"
    return 0
  fi

  local pod=$1
  local namespace=$2
  local container=$3

  local cmd=(kubectl exec -it)
  if [[ -n "$namespace" ]]; then
    cmd+=(-n "$namespace")
  fi
  cmd+=("$pod")
  if [[ -n "$container" ]]; then
    cmd+=(-c "$container")
  fi
  cmd+=(-- sh -c "zsh || bash || sh")

  "${cmd[@]}"
}

function kpsh() {
  local service=$1
  local env=$2
  local pod=$3

  local namespace=$(get_namespace_for "$service" "$env")

  if [[ -z "$pod" ]]; then
    pod=$(fkp "$namespace")
    if [[ -z "$pod" ]]; then
      return 1
    fi
  fi

  local containers=$(kubectl get pod "$pod" -n "$namespace" -o jsonpath='{.spec.containers[*].name}')
  local container

  if [[ $(echo "$containers" | wc -w) -gt 1 ]]; then
    echo "🔍 Multiple containers found, select one:"
    container=$(echo "$containers" | tr ' ' '\n' |
      fzf $(fzf_select_opts) --prompt="Select Container: ")
    if [[ -z "$container" ]]; then
      echo "❌ No container selected."
      return 1
    fi
  fi

  kinto "$pod" "$namespace" "$container"
}

# Deployment Management

function kdrst() {
  # Restart deployment (service/env aware)
  local service=$1
  local env=$2
  local deployment=$3

  local namespace=$(get_namespace_for "$service" "$env")

  if [[ -z "$deployment" ]]; then
    deployment=$(fkd "$namespace")
    if [[ -z "$deployment" ]]; then
      return 1
    fi
  fi

  echo "Restarting deployment: $deployment in namespace $namespace"
  kubectl rollout restart deployment "$deployment" -n "$namespace"

  echo "Checking rollout status (Ctrl+C to exit)..."
  kubectl rollout status deployment "$deployment" -n "$namespace"
}

function kdscale() {
  # Scale deployment (service/env aware)
  local service=$1
  local env=$2
  local deployment=$3

  local namespace=$(get_namespace_for "$service" "$env")

  if [[ -z "$deployment" ]]; then
    deployment=$(fkd "$namespace")
    if [[ -z "$deployment" ]]; then
      return 1
    fi
  fi

  local current_replicas=$(kubectl get deployment "$deployment" -n "$namespace" -o jsonpath='{.spec.replicas}')
  echo "Deployment: $deployment"
  echo "Current replicas: $current_replicas"
  echo -n "Enter new replica count (0-20): "
  read replicas

  if [[ "$replicas" =~ ^[0-9]+$ && $replicas -le 20 ]]; then
    echo "Scaling deployment: $deployment to $replicas replicas in namespace $namespace"
    kubectl scale deployment "$deployment" --replicas="$replicas" -n "$namespace"

    echo "Waiting for scaling operation to complete..."
    kubectl rollout status deployment "$deployment" -n "$namespace"
  else
    echo "Invalid input or too many replicas requested (max 20)"
  fi
}

# Service Port Forwarding

function kspf() {
  # Port forward to service (service/env aware)
  local service=$1
  local env=$2
  local k8s_service=$3

  local namespace=$(get_namespace_for "$service" "$env")

  if [[ -z "$k8s_service" ]]; then
    k8s_service=$(fksvc "$namespace")
    if [[ -z "$k8s_service" ]]; then
      return 1
    fi
  fi

  # Get available ports from the service
  local ports=$(kubectl get service "$k8s_service" -n "$namespace" -o jsonpath='{.spec.ports[*].port}')
  local port

  if [[ $(echo "$ports" | wc -w) -gt 1 ]]; then
    port=$(echo "$ports" | tr ' ' '\n' | fzf --height=40% --border --prompt="Select Service Port: ")
    if [[ -z "$port" ]]; then
      echo "No port selected."
      return 1
    fi
  else
    port=$ports
  fi

  echo -n "Local port to use (default $port): "
  read local_port
  local_port=${local_port:-$port}

  echo "🔌 Port forwarding $k8s_service:$port to localhost:$local_port"
  echo "   Namespace: $namespace"
  echo "   Service: $service (env: $env)"
  echo "   Press Ctrl+C to stop"
  kubectl port-forward service/"$k8s_service" -n "$namespace" "$local_port:$port"
}

# Secret Viewing

function ksview() {
  # View Secret contents (service/env aware)
  local service=$1
  local env=$2
  local secret=$3

  local namespace=$(get_namespace_for "$service" "$env")

  if [[ -z "$secret" ]]; then
    secret=$(fksecret "$namespace")
    if [[ -z "$secret" ]]; then
      return 1
    fi
  fi

  echo "Secret: $secret"
  echo "Namespace: $namespace"
  echo "Service: $service (env: $env)"
  echo "-------------"

  # Try to use yq for better formatting if available
  if command -v yq >/dev/null 2>&1; then
    kubectl get secret "$secret" -n "$namespace" -o yaml | yq e '.data | map_values(@base64d)' - | less
  else
    # Fallback to manual decoding
    kubectl get secret "$secret" -n "$namespace" -o jsonpath='{.data}' |
      sed 's/:/\n/g' |
      sed 's/{//g' |
      sed 's/}//g' |
      sed 's/"//g' |
      sed 's/,/\n/g' |
      while read line; do
        if [[ "$line" =~ ^[a-zA-Z0-9_-]+$ ]]; then
          key=$line
        else
          echo "$key: $(echo $line | base64 --decode)"
        fi
      done | less
  fi
}

# Pod Health Checking

function kpods_check() {
  # Check for problematic pods (service/env aware)
  local service=$1
  local env=$2

  local namespace=$(get_namespace_for "$service" "$env")

  echo "Checking pods in namespace: $namespace"
  echo "Service: $service (env: $env)"

  kubectl get pods -n "$namespace" -o custom-columns=NAME:.metadata.name,STATUS:.status.phase,RESTARTS:.status.containerStatuses[0].restartCount,AGE:.metadata.creationTimestamp |
    awk 'NR>1 && ($2!="Running" || $3>0) {print $0}' |
    (grep -v '^$' || echo "All pods are healthy!")
}

# Context Switching

function kctx() {
  # Switch to context
  local ctx=$(kubectl config get-contexts -o name | fzf --height=40% --border --prompt="Switch to Context: ")
  if [[ -n "$ctx" ]]; then
    kubectl config use-context "$ctx"
    echo "Switched to context: $ctx"
  fi
}

# Pod and Job Logs

function kplogs() {
 if [[ "$1" == "-h" ]]; then
   echo "Usage: kplogs [service] [env] [pod] [container]"
   echo "Interactive pod logs viewer with streaming support"
   echo ""
   echo "Options:"
   echo "  -f, --follow    Follow logs (stream)"
   echo "  --tail N        Show last N lines"
   echo ""
   echo "Examples:"
   echo "  kplogs                    # Interactive pod selection"
   echo "  kplogs myservice prod     # Select pod from service/env"
   echo "  kplogs -f                 # Stream logs"
   return 0
 fi

  # Interactive pod logs viewer (service/env aware)
 local follow=false
 local tail_lines=""

 # Parse flags
 while [[ $# -gt 0 ]]; do
   case "$1" in
     -f|--follow)
       follow=true
       shift
       ;;
     --tail)
       tail_lines="$2"
       shift 2
       ;;
     *)
       break
       ;;
   esac
 done

  local service=$1
  local env=$2
  local pod=$3

  local namespace=$(get_namespace_for "$service" "$env")

  if [[ -z "$pod" ]]; then
    pod=$(fkp "$namespace")
    if [[ -z "$pod" ]]; then
      return 1
    fi
  fi

  local containers=$(kubectl get pod "$pod" -n "$namespace" -o jsonpath='{.spec.containers[*].name}')
  local container

  if [[ $(echo "$containers" | wc -w) -gt 1 ]]; then
    container=$(echo "$containers" | tr ' ' '\n' | fzf --height=40% --border --prompt="Select Container: ")
    if [[ -z "$container" ]]; then
      echo "No container selected."
      return 1
    fi
  fi

  local log_cmd="kubectl logs -n $namespace $pod"
  if [[ -n "$container" ]]; then
    log_cmd="$log_cmd -c $container"
  fi
  if [[ "$follow" == true ]]; then
    log_cmd="$log_cmd -f"
  fi
  if [[ -n "$tail_lines" ]]; then
    log_cmd="$log_cmd --tail=$tail_lines"
  fi

  echo "📋 Viewing logs for: $pod" >&2
  if [[ -n "$container" ]]; then
    echo "📦 Container: $container" >&2
  fi
  echo "📍 Namespace: $namespace" >&2
  if [[ "$follow" == true ]]; then
    echo "🔄 Streaming logs (press Ctrl+C to exit)" >&2
  fi

  eval "$log_cmd"
}

function kjlogs() {
  # View logs for a job
  local service=$1
  local env=$2
  local job=$3

  local namespace=$(get_namespace_for "$service" "$env")

  if [[ -z "$job" ]]; then
    job=$(fkjob "$namespace")
    if [[ -z "$job" ]]; then
      return 1
    fi
  fi

  local pod=$(kubectl get pods -n "$namespace" -l job-name="$job" -o custom-columns=NAME:.metadata.name --no-headers | head -1)
  echo "Viewing logs for job $job (pod $pod) in namespace $namespace"
  echo "Service: $service (env: $env)"
  kubectl logs -n "$namespace" "$pod"
}

# Port Forwarding Helpers

function kubeForwardPorts() {
  local namespace=$1
  local service=$2
  shift 2

  local cmd="kpf -n $namespace $service $*"
  eval "$cmd"
}

function kfwd() {
  local app=$1
  local env=$2

  local namespace=$(get_namespace_for "$app" "$env")
  local service=$(get_service_for "$app" "$env")
  local ports=$(get_port_for "$app" "$env")

  local cmd="kubeForwardPorts $namespace $service $ports"
  echo "$cmd"
  eval "$cmd"
}

# Initialize kubernetes completion cache integration
# This integrates cache updates with context switching functions
if [[ -f "$ZSH_CONFIG_DIR/completions/utils/_kubernetes-integration" ]]; then
  source "$ZSH_CONFIG_DIR/completions/utils/_kubernetes-integration"
fi
