# Docker Desktop installs CLI helpers here when enabled.
if [[ -d "$HOME/.docker/bin" ]]; then
  export PATH="$PATH:$HOME/.docker/bin"
fi

#
# ~/.bash_profile
#

[[ -f ~/.bashrc ]] && . ~/.bashrc

# Added by LM Studio CLI (lms)
export PATH="$PATH:/home/jfranco/.lmstudio/bin"
# End of LM Studio CLI section
