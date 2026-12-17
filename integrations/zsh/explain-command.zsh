[[ $- == *i* ]] || return

_apriell_explain_command() {
  if [[ -z ${BUFFER//[[:space:]]/} ]]; then
    zle -M 'Type a command before asking for an explanation.'
    return 0
  fi

  zle -M 'Explaining command…'
  zle -R
  local explanation
  explanation=$(print -rn -- "$BUFFER" | command python3 "$HOME/.config/quickshell/apriell/helpers/ExplainCommand.py" 2>/dev/null)
  if (( $? != 0 )) || [[ -z $explanation ]]; then
    zle -M 'Explanation unavailable. Your command is unchanged.'
    return 0
  fi
  zle -I
  print -r -- "$explanation"
  zle -R
}

_apriell_bind_explain_command() {
  bindkey -M viins '^X^G' apriell-explain-command
  bindkey -M vicmd '^X^G' apriell-explain-command
  bindkey -M emacs '^X^G' apriell-explain-command
}

zle -N apriell-explain-command _apriell_explain_command
_apriell_bind_explain_command
if (( ${+functions[zvm_bindkey]} )); then
  zvm_after_init_commands+=(_apriell_bind_explain_command)
  zvm_after_lazy_keybindings_commands+=(_apriell_bind_explain_command)
fi
