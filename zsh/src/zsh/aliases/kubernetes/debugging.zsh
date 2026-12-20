function kdesc() {
  # Interactive resource description (service/env aware)
  local service=$1
  local env=$2

  local namespace=$(get_namespace_for "$service" "$env")
  local resource_type=$(echo -e "pod\ndeployment\nservice\nconfigmap\nsecret\njob\ningress" | fzf --height=40% --border --prompt="Select Resource Type: ")

  if [[ -n "$resource_type" ]]; then
    local resource
    case "$resource_type" in
      pod) resource=$(fkp "$namespace") ;;
      deployment) resource=$(fkd "$namespace") ;;
      service) resource=$(fksvc "$namespace") ;;
      configmap) resource=$(fkcm "$namespace") ;;
      secret) resource=$(fksecret "$namespace") ;;
      job) resource=$(fkjob "$namespace") ;;
      ingress) resource=$(kubectl get ingress -n "$namespace" -o custom-columns=NAME:.metadata.name --no-headers | fzf --height=40% --border --prompt="Select Ingress: ") ;;
    esac

    if [[ -n "$resource" ]]; then
      echo "Describing $resource_type: $resource"
      echo "Namespace: $namespace"
      echo "Service: $service (env: $env)"
      kubectl describe "$resource_type" "$resource" -n "$namespace" | less
    fi
  fi
}

function kevents() {
  # Show events for namespace (service/env aware)
  local service=$1
  local env=$2

  local namespace=$(get_namespace_for "$service" "$env")

  echo "Events in namespace: $namespace"
  echo "Service: $service (env: $env)"
  kubectl get events -n "$namespace" --sort-by='.lastTimestamp' | less
}

function kgetall() {
  # Get all resources in a namespace (service/env aware)
  local service=$1
  local env=$2

  local namespace=$(get_namespace_for "$service" "$env")

  echo "All resources in namespace: $namespace"
  echo "Service: $service (env: $env)"
  kubectl get all -n "$namespace"
}

function kwho_am_i() {
  # Show current kubernetes context and user info
  local ctx=$(kubectl config current-context)
  local user=$(kubectl config view -o jsonpath="{.contexts[?(@.name==\"$ctx\")].context.user}")
  local ns=$(kubectl config view --minify -o jsonpath='{..namespace}')

  echo "Context: $ctx"
  echo "User: $user"
  echo "Namespace: ${ns:-default}"
  echo "Server: $(kubectl config view -o jsonpath="{.clusters[?(@.name==\"$(kubectl config view -o jsonpath="{.contexts[?(@.name==\"$ctx\")].context.cluster}")\")].cluster.server}")"
}
