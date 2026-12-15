# ~/.bashrc for the live session.
[[ $- != *i* ]] && return

PS1='[\u@\h \W]\$ '
alias ls='ls --color=auto'
alias ll='ls -la'
alias grep='grep --color=auto'
