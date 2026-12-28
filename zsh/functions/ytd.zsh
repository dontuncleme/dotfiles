# ytd used to be an alias, and a live shell re-sourcing this file would expand it in the definition below
unalias ytd 2>/dev/null

# ytd [url]: pick quality, folder and file name in a menu, then download
ytd() {
	local url=$1 table title choice format dir name
	local -a rows extra

	if [[ -z $url ]]; then
		url=$(gum input --char-limit 0 --header "Video link" --placeholder "https://") || return
		[[ -n $url ]] || return 1
	fi

	# the title, cleaned up for use as a file name, prints on the last line after the formats table.
	# -I 1 keeps a playlist-only link to its first video, so there is one table and one title
	table=$(gum spin --show-output --title "Fetching formats" -- yt-dlp --no-playlist -I 1 -F -O filename -o '%(title)s' "$url") || return
	title=${table##*$'\n'}
	# rows start two lines below the ID header, worst first, so reverse them to put the best on top.
	# Storyboards are preview images, not video
	rows=(${(Oaf)"$(sed -n '/^ID /,$p' <<<"$table" | tail -n +3 | sed '$d' | grep -v storyboard)"})

	choice=$(gum choose --header "Quality" best "audio mp3" "${rows[@]}") || return
	dir=$(gum input --header "Folder" --value "$HOME/Downloads") || return
	name=$(gum input --header "File name" --value "$title") || return
	[[ -z $name ]] && name=$title

	# the /fallbacks cover sites that have no separate audio stream
	case $choice in
		best) format='bv*+ba/b' ;;
		'audio mp3') format='ba/b'; extra=(-x --audio-format mp3) ;;
		*'video only'*) format="${choice%% *}+ba/${choice%% *}" ;;
		*) format=${choice%% *} ;;
	esac

	# yt-dlp reads % in -o as a template field, so double it to keep it literal
	yt-dlp --no-playlist -I 1 -f "$format" "${extra[@]}" --merge-output-format mp4 -P "${dir/#\~/$HOME}" -o "${name//\%/%%}.%(ext)s" "$url"
}
