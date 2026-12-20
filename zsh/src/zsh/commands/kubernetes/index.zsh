# Sources every file in this folder. core.zsh sorts first, which the others
# rely on: it loads the fzf helpers and defines the shared namespace helpers.
for kubernetes_file in ${${(%):-%x}:A:h}/*.zsh(N); do
  [[ $kubernetes_file == */index.zsh ]] || source "$kubernetes_file"
done
unset kubernetes_file
