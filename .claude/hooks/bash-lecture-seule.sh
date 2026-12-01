#!/bin/bash
# PreToolUse sur Bash, dans le frontmatter des agents en lecture seule.
# Liste blanche : tout ce qui n'est pas reconnu est refusé (exit 2).
# Usage : bash-lecture-seule.sh revue|securite
export LC_ALL=C
agent=$1

refuse() {
  echo "Refusé (agent en lecture seule) : $1" >&2
  exit 2
}

entree=$(cat)
commande=$(jq -er '.tool_input.command | strings' <<<"$entree") || refuse "entrée illisible"

# Découpe la commande en mots sans rien exécuter. Hors guillemets, seuls des caractères
# inertes pour le shell passent : ni opérateur, ni redirection, ni expansion, ni saut de ligne.
mots=()
mot=""
debute=0
etat=nu
for ((i = 0; i < ${#commande}; i++)); do
  c=${commande:i:1}
  case "$etat" in
    simple)
      if [[ $c == "'" ]]; then etat=nu; else mot+=$c; fi
      ;;
    double)
      case "$c" in
        '"') etat=nu ;;
        '$' | '`' | '\' | '!') refuse "caractère $c entre guillemets doubles, utilise des guillemets simples" ;;
        *) mot+=$c ;;
      esac
      ;;
    nu)
      case "$c" in
        "'")
          etat=simple
          debute=1
          ;;
        '"')
          etat=double
          debute=1
          ;;
        ' ')
          if ((debute)); then mots+=("$mot"); fi
          mot=""
          debute=0
          ;;
        [a-zA-Z0-9_./:=@,+%^-])
          mot+=$c
          debute=1
          ;;
        '~')
          ((debute)) || refuse "~ en début de mot"
          mot+=$c
          ;;
        *) refuse "caractère interdit hors guillemets (une seule commande simple, sans pipe ni redirection)" ;;
      esac
      ;;
  esac
done
[[ $etat == nu ]] || refuse "guillemet non fermé"
if ((debute)); then mots+=("$mot"); fi
[[ ${mots[0]} == git || ${mots[0]} == gh ]] || refuse "seuls git et gh sont permis"

options_git_log=" --oneline --all --stat --name-only --name-status --patch --no-patch --graph --decorate --follow --format --pretty --abbrev-commit --max-count --since --until --author --grep --diff-filter --pickaxe-regex --reverse --no-merges --merges --first-parent --date "
options_git_ls=" --cached --others --ignored --exclude-standard --deleted --modified "
options_git_grep=" --cached --line-number --ignore-case --files-with-matches --count --extended-regexp --fixed-strings --perl-regexp --word-regexp "
options_gh=" --json --jq --comments --limit --state --label --search --name-only --patch --color --head --base "

# Une option courte peut en cacher une autre (-nO) : les lettres sont listées aussi.
case "$agent:${mots[0]} ${mots[1]}" in
  revue:"git log" | securite:"git log")
    longues=$options_git_log
    courtes='^-([0-9]+|[pisEF]+|n[0-9]*|[SG].*)$'
    debut=2
    ;;
  securite:"git ls-files")
    longues=$options_git_ls
    courtes='^-[coisdmz]+$'
    debut=2
    ;;
  securite:"git grep")
    longues=$options_git_grep
    courtes='^-([nilcIEFPGwhHe]+|[ABC][0-9]+)$'
    debut=2
    ;;
  revue:"gh pr" | securite:"gh pr")
    [[ ${mots[2]} =~ ^(view|diff|list|checks)$ ]] || refuse "gh pr : view, diff, list ou checks"
    longues=$options_gh
    courtes='^-[LSlsq]$'
    debut=3
    ;;
  revue:"gh issue" | securite:"gh issue")
    [[ ${mots[2]} =~ ^(view|list)$ ]] || refuse "gh issue : view ou list"
    longues=$options_gh
    courtes='^-[LSlsq]$'
    debut=3
    ;;
  *) refuse "« ${mots[0]} ${mots[1]} » n'est pas dans la liste de l'agent « $agent »" ;;
esac

chemins=0
for m in "${mots[@]:debut}"; do
  if [[ ${mots[0]} == gh && $m == *://* ]]; then refuse "pas d'URL, utilise un numéro"; fi
  if ((chemins)); then continue; fi
  case "$m" in
    --) if [[ ${mots[0]} == git ]]; then chemins=1; else refuse "--"; fi ;;
    --*) [[ $longues == *" ${m%%=*} "* ]] || refuse "option ${m%%=*}" ;;
    -*) [[ $m =~ $courtes ]] || refuse "option $m" ;;
  esac
done
exit 0
