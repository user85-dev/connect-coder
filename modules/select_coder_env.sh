#!/bin/bash

CODER_USER=$(coder whoami | grep -Po '\w+\d+' | tail -n1)

readarray -t KEYS <<<"$(coder list --search owner:me | grep -Po "${CODER_USER}/\K[\w\-]+(?=\s.*\sStarted\s)")"

declare -A CODER_SSH_LIST

for key in "${KEYS[@]}"; do
	CODER_SSH_LIST["$key"]="main.${key}.${CODER_USER}.coder"
done

select_environment() {
	if [[ -n "${1-}" ]]; then
		if [[ -n "${TMUX_PANE-}" ]]; then
			echo "Will try to use TMUX workspace"
			session_name=$(tmux list-panes -t "$TMUX_PANE" -F '#S' | head -n1)

			if echo "${KEYS[@]}" | grep -q -w "$session_name"; then
				ssh_host="${CODER_SSH_LIST[$session_name]}"
				export SSH_HOST="$ssh_host"
				export SELECTED_CODER="$session_name"
				return 0
			else
				echo "Session $session_name not found in coder list"
			fi
		fi
	fi

	echo "Environments:"
	i=1
	for key in "${KEYS[@]}"; do
		echo "$i. $key"
		((i++))
	done

	read -p "Choose the environment: " user_choice

	if ! [[ "$user_choice" =~ ^[0-9]+$ ]]; then
		echo "Input must be a number."
		exit 1
	fi

	if ((user_choice < 1 || user_choice > ${#KEYS[@]})); then
		echo "Input must be between 1 and ${#KEYS[@]}"
		exit 1
	fi

	selected_key="${KEYS[$((user_choice - 1))]}"
	ssh_host="${CODER_SSH_LIST[$selected_key]}"

	export SSH_HOST="$ssh_host"
	export SELECTED_CODER="$selected_key"
}
