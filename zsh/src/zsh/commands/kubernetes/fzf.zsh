# The fzf kubernetes browsers: pick a resource interactively.

function fkns() {
  # Interactive namespace selection
  local ns=$(kubectl get namespace -o custom-columns=NAME:.metadata.name --no-headers | fzf --height=40% --border --prompt="Select Namespace: ")
  if [[ -n "$ns" ]]; then
    echo "$ns" | copy
    echo "$ns"
  fi
}

function fkctx() {
  # Interactive context selection
  local ctx=$(kubectl config get-contexts -o name | fzf --height=40% --border --prompt="Select Context: ")
  if [[ -n "$ctx" ]]; then
    echo "$ctx" | copy
    echo "$ctx"
  fi
}

function fkp() {
 if [[ "$1" == "-h" ]]; then
   echo "Usage: fkp [service] [env] | fkp [namespace]"
   echo "Interactive pod selection with enhanced preview"
   echo "Shows pod status, events, and resource usage"
   echo ""
   echo "FZF Key Bindings:"
   echo "  Enter     - Select pod (copy to clipboard)"
   echo "  Ctrl-S    - Show detailed pod description"
   echo "  Ctrl-L    - View pod logs"
   echo "  Ctrl-E    - Shell into pod"
   echo "  Ctrl-R    - Restart pod (delete to trigger restart)"
   echo "  Alt-P     - Toggle preview"
   echo "  Ctrl-C    - Cancel"
   return 0
 fi

  # Interactive pod selection
  local namespace=$(resolve_namespace "$1" "$2")
  [[ -z "$namespace" ]] && return 1

 echo "🔍 Fetching pods in namespace: $namespace" >&2

  # Get pod list without headers and use fzf to select
  local pod_line
  pod_line=$(kubectl get pods -n "$namespace" \
    -o "custom-columns=NAME:.metadata.name,STATUS:.status.phase,RESTARTS:.status.containerStatuses[0].restartCount,AGE:.metadata.creationTimestamp" \
    --no-headers --sort-by=.metadata.creationTimestamp | \
    fzf $(fzf_git_opts) \
        --preview="$ZSH_PREVIEWS_DIR/kubernetes-pod.zsh {} $namespace" \
        --bind="ctrl-l:execute(kubectl logs -n $namespace {1} -f)" \
        --bind="ctrl-e:execute(kubectl exec -it -n $namespace {1} -- /bin/bash || kubectl exec -it -n $namespace {1} -- /bin/sh)" \
        --bind="ctrl-r:execute(kubectl delete pod -n $namespace {1})" \
        --bind="ctrl-s:execute(kubectl describe pod -n $namespace {1} | less -R)" \
        --header="Enter=select, Ctrl-L=logs, Ctrl-E=shell, Ctrl-R=restart, Ctrl-S=describe")

  if [[ -n "$pod_line" ]]; then
    # Extract just the pod name (first column)
    local pod_name=$(echo "$pod_line" | awk '{print $1}')
    echo "$pod_name" | pbcopy
    echo "✅ Selected pod: $pod_name (copied to clipboard)" >&2
    echo "$pod_name"
    return 0
  else
    echo "❌ No pod selected." >&2
    return 1
  fi
}

function fks() {
  if [[ "$1" == "-h" ]]; then
    echo "Usage: fks [namespace]"
    echo "Interactive service browser with enhanced preview"
    echo "Shows service details, endpoints, and associated pods"
    echo ""
    echo "FZF Key Bindings:"
    echo "  Enter     - Select service (copy to clipboard)"
    echo "  Ctrl-S    - Show detailed service description"
    echo "  Ctrl-P    - Port-forward to service"
    echo "  Ctrl-E    - Show endpoints"
    echo "  Alt-P     - Toggle preview"
    echo "  Ctrl-C    - Cancel"
    return 0
  fi

  local namespace=$(resolve_namespace "$1" "$2")
  [[ -z "$namespace" ]] && return 1

  echo "🔍 Fetching services in namespace: $namespace" >&2

  # Get service list
  local service_line
  service_line=$(kubectl get services -n "$namespace" \
    -o "custom-columns=NAME:.metadata.name,TYPE:.spec.type,CLUSTER-IP:.spec.clusterIP,EXTERNAL-IP:.status.loadBalancer.ingress[0].ip,PORTS:.spec.ports[*].port" \
    --no-headers | \
    fzf $(fzf_git_opts) \
        --preview="$ZSH_PREVIEWS_DIR/kubernetes-service.zsh {} $namespace" \
        --bind="ctrl-p:execute(echo 'Port-forward: kubectl port-forward -n $namespace service/{1} LOCAL_PORT:SERVICE_PORT')" \
        --bind="ctrl-e:execute(kubectl get endpoints -n $namespace {1})" \
        --bind="ctrl-s:execute(kubectl describe service -n $namespace {1} | less -R)" \
        --header="Enter=select, Ctrl-P=port-forward info, Ctrl-E=endpoints, Ctrl-S=describe")

  if [[ -n "$service_line" ]]; then
    local service_name=$(echo "$service_line" | awk '{print $1}')
    echo "$service_name" | pbcopy
    echo "✅ Selected service: $service_name (copied to clipboard)" >&2
    echo "$service_name"
    return 0
  else
    echo "❌ No service selected." >&2
    return 1
  fi
}

function fkd() {
  local namespace=$(resolve_namespace "$1" "$2")
  [[ -z "$namespace" ]] && return 1

  local depl_line=$(kubectl get deployments -n "$namespace" -o "custom-columns=NAME:.metadata.name,READY:.status.readyReplicas,UP-TO-DATE:.status.updatedReplicas,AVAILABLE:.status.availableReplicas,AGE:.metadata.creationTimestamp" --no-headers | fzf --height=40% --border --prompt="Select Deployment ($namespace): ")

  if [[ -n "$depl_line" ]]; then
    local deployment_name=$(echo "$depl_line" | awk '{print $1}')
    echo "$deployment_name" | copy
    echo "$deployment_name"
    return 0
  else
    echo "No deployment selected."
    return 1
  fi
}

function fksvc() {
  local namespace=$(resolve_namespace "$1" "$2")
  [[ -z "$namespace" ]] && return 1

  local svc_line=$(kubectl get services -n "$namespace" -o "custom-columns=NAME:.metadata.name,TYPE:.spec.type,CLUSTER-IP:.spec.clusterIP,EXTERNAL-IP:.status.loadBalancer.ingress[0].ip,PORTS:.spec.ports[0].port" --no-headers | fzf --height=40% --border --prompt="Select Service ($namespace): ")

  if [[ -n "$svc_line" ]]; then
    local service_name=$(echo "$svc_line" | awk '{print $1}')
    echo "$service_name" | copy
    echo "$service_name"
    return 0
  else
    echo "No service selected."
    return 1
  fi
}

function fkcm() {
  local namespace=$(resolve_namespace "$1" "$2")
  [[ -z "$namespace" ]] && return 1

  local cm=$(kubectl get configmaps -n "$namespace" -o custom-columns=NAME:.metadata.name,DATA:.data | fzf --height=40% --border --prompt="Select ConfigMap ($namespace): ")

  if [[ -n "$cm" ]]; then
    local cm_name=$(echo "$cm" | awk '{print $1}')
    echo "$cm_name" | copy
    echo "$cm_name"
    return 0
  else
    echo "No ConfigMap selected."
    return 1
  fi
}

function fksecret() {
  local namespace=$(resolve_namespace "$1" "$2")
  [[ -z "$namespace" ]] && return 1

  local secret=$(kubectl get secrets -n "$namespace" -o custom-columns=NAME:.metadata.name,TYPE:.type,DATA:.data | fzf --height=40% --border --prompt="Select Secret ($namespace): ")

  if [[ -n "$secret" ]]; then
    local secret_name=$(echo "$secret" | awk '{print $1}')
    echo "$secret_name" | copy
    echo "$secret_name"
    return 0
  else
    echo "No Secret selected."
    return 1
  fi
}

function fkjob() {
  local namespace=$(resolve_namespace "$1" "$2")
  [[ -z "$namespace" ]] && return 1

  local job=$(kubectl get jobs -n "$namespace" -o custom-columns=NAME:.metadata.name,COMPLETIONS:.status.succeeded,DURATION:.status.completionTime,AGE:.metadata.creationTimestamp | fzf --height=40% --border --prompt="Select Job ($namespace): ")

  if [[ -n "$job" ]]; then
    local job_name=$(echo "$job" | awk '{print $1}')
    echo "$job_name" | copy
    echo "$job_name"
    return 0
  else
    echo "No Job selected."
    return 1
  fi
}
