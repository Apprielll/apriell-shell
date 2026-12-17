[[ $- == *i* ]] || return

_apriell_generate_command() {
  local request=${BUFFER#\?\?}
  while [[ $request == [[:space:]]* ]]; do
    request=${request#?}
  done
  if [[ -z $request ]]; then
    zle -M 'Type ?? followed by a plain-English request.'
    return 0
  fi

  zle -M 'Generating command…'
  zle -R
  local result
  result=$(print -rn -- "$request" | command python3 "$HOME/.config/quickshell/apriell/helpers/GenerateCommand.py" 2>/dev/null)
  if (( $? != 0 )) || [[ $result != *$'\n'* ]]; then
    zle -M 'Command generation failed. Check provider settings; your request is unchanged.'
    return 0
  fi

  local warning=${result%%$'\n'*}
  local command=${result#*$'\n'}
  [[ -n $command ]] || return 0
  BUFFER=$command
  CURSOR=${#BUFFER}
  if [[ $warning == REVIEW ]]; then
    zle -M 'Review and edit this suggestion before pressing Enter to run it.'
  elif [[ $warning == DISK_SCAN ]]; then
    zle -M 'Folder-size scan may take time. Review before pressing Enter.'
  else
    zle -M "WARNING: $warning. Review and edit before pressing Enter."
  fi
  zle redisplay
}

_apriell_generate_accept_line() {
  if [[ $BUFFER == '?? '* ]]; then
    _apriell_generate_command
  else
    zle .accept-line
  fi
}

zle -N apriell-generate-command _apriell_generate_command
zle -N accept-line _apriell_generate_accept_line
