[[ $- == *i* ]] || return

autoload -Uz edit-command-line
zle -N edit-command-line

_apriell_edit_command_line() {
  if ! (( $+commands[nvim] )); then
    zle -M 'Neovim is unavailable. Your command is unchanged.'
    return 0
  fi

  local -x NVIM_APPNAME=nvimrl
  local original=$BUFFER
  zle edit-command-line
  if [[ $BUFFER == $original ]]; then
    zle -M 'Command unchanged.'
  else
    zle -M 'Review the edited command before pressing Enter.'
  fi
}

_apriell_bind_edit_command_line() {
  bindkey -M viins '^X^E' apriell-edit-command-line
  bindkey -M vicmd '^X^E' apriell-edit-command-line
  bindkey -M emacs '^X^E' apriell-edit-command-line
}

zstyle ':zle:apriell-edit-command-line' editor nvim -i NONE -c 'let g:autosave_enabled = v:false | setlocal filetype=zsh noundofile'
zle -N apriell-edit-command-line _apriell_edit_command_line
_apriell_bind_edit_command_line
if (( ${+functions[zvm_bindkey]} )); then
  zvm_after_init_commands+=(_apriell_bind_edit_command_line)
  zvm_after_lazy_keybindings_commands+=(_apriell_bind_edit_command_line)
fi
