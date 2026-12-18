[[ $- == *i* ]] || return

zmodload zsh/datetime
autoload -Uz add-zsh-hook

typeset -g _apriell_command_started=''
typeset -g _apriell_command_label='Terminal command'

_apriell_long_command_preexec() {
  local first=${1%%[[:space:]]*}
  case $first in
    npm|pnpm|yarn|bun|cargo|make|ninja|cmake|git|pacman|paru|yay|docker|podman|python|python3|pytest|pip|pip3|uv|go|rustc|gcc|g++|clang|curl|wget|rsync|scp|ssh|ffmpeg|node|mvn|gradle)
      _apriell_command_label=$first
      ;;
    *)
      _apriell_command_label='Terminal command'
      ;;
  esac
  _apriell_command_started=$EPOCHREALTIME
}

_apriell_long_command_precmd() {
  local -i exit_code=$?
  [[ -n $_apriell_command_started ]] || return 0

  local started=$_apriell_command_started
  _apriell_command_started=''

  local threshold_text=${APRIELL_LONG_COMMAND_SECONDS:-30}
  [[ $threshold_text == <-> ]] || threshold_text=30
  local -i threshold=$threshold_text
  (( threshold > 0 )) || threshold=30

  local -F 3 elapsed
  (( elapsed = EPOCHREALTIME - started ))
  (( elapsed >= threshold )) || return 0

  local -i seconds
  (( seconds = elapsed + 0.5 ))
  local duration
  if (( seconds >= 60 )); then
    duration="$(( seconds / 60 ))m $(( seconds % 60 ))s"
  else
    duration="${seconds}s"
  fi

  local result_label='Successful'
  (( exit_code == 0 )) || result_label='Failed'
  local body="Command: ${_apriell_command_label}
Duration: ${duration}
Status: ${result_label}
Exit Code: ${exit_code}"

  command notify-send --app-name=Apriell --urgency=normal 'Command Completed' "$body" >/dev/null 2>&1 &!
  command python3 "$HOME/.config/quickshell/apriell/helpers/PhonePush.py" "$$:$started" "$_apriell_command_label" "$seconds" "$exit_code" >/dev/null 2>&1 &!
  return 0
}

add-zsh-hook preexec _apriell_long_command_preexec
add-zsh-hook precmd _apriell_long_command_precmd
preexec_functions=(_apriell_long_command_preexec ${preexec_functions:#_apriell_long_command_preexec})
precmd_functions=(_apriell_long_command_precmd ${precmd_functions:#_apriell_long_command_precmd})

source "${${(%):-%x}:A:h}/generate-command.zsh"
source "${${(%):-%x}:A:h}/explain-command.zsh"
source "${${(%):-%x}:A:h}/edit-command-line.zsh"
